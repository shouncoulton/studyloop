"""Plays the StudyLoop demo on a running Android emulator and records one clip per scene.

Used by .github/workflows/record-demo.yml (run from the project root). Needs only
Python 3 and adb. It finds buttons by their on-screen text, using the accessibility
tree that `uiautomator dump` reads, and taps them like a user would.

The scenes match the ids in demo/narration.json. Clips go to demo/out/clips.
If something fails, a screenshot and the screen tree are saved to demo/out/debug.
"""
import os
import re
import shlex
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PACKAGE = 'com.shoun.studyloop'
APK = 'build/app/outputs/flutter-apk/app-release.apk'
OUT = 'demo/out'
CLIPS = f'{OUT}/clips'
DEBUG = f'{OUT}/debug'
PASSWORD = os.environ.get('TEST_PASSWORD', '')


# ---------------------------------------------------------------- adb helpers

def log(message):
    print(f'[{time.strftime("%H:%M:%S")}] {message}', flush=True)


def adb(*args, check=True, timeout=60, binary=False):
    result = subprocess.run(['adb', *args], capture_output=True, timeout=timeout)
    if check and result.returncode != 0:
        raise RuntimeError(f'adb {" ".join(args)} failed: {result.stderr.decode(errors="replace")}')
    return result.stdout if binary else result.stdout.decode(errors='replace')


def shell(command, **kwargs):
    return adb('shell', command, **kwargs)


def pause(seconds):
    time.sleep(seconds)


# ------------------------------------------------------------ reading the screen

class Node:
    def __init__(self, element):
        text, desc = element.get('text', ''), element.get('content-desc', '')
        self.label = (desc or text).strip()
        self.is_field = element.get('class', '').endswith('EditText')
        left, top, right, bottom = map(int, re.findall(r'\d+', element.get('bounds', '0,0,0,0')))
        self.left, self.top, self.right, self.bottom = left, top, right, bottom

    @property
    def centre(self):
        return (self.left + self.right) // 2, (self.top + self.bottom) // 2

    @property
    def visible(self):
        return self.right > self.left and self.bottom > self.top

    @property
    def first_line(self):
        return self.label.split('\n')[0].strip().lower()


def screen():
    """The visible elements, top to bottom."""
    for _ in range(5):
        out = adb('exec-out', 'uiautomator', 'dump', '/dev/tty', check=False, timeout=60)
        start, end = out.find('<?xml'), out.find('</hierarchy>')
        if start >= 0 and end > start:
            root = ET.fromstring(out[start:end + len('</hierarchy>')])
            nodes = [Node(e) for e in root.iter('node')]
            return sorted((n for n in nodes if n.visible), key=lambda n: (n.top, n.left))
        pause(1)
    return []


def matches(nodes, label):
    """Exact first line first, then 'starts with', then 'contains'."""
    want = label.lower()
    tests = (lambda n: n.first_line == want,
             lambda n: n.first_line.startswith(want),
             lambda n: want in n.label.lower())
    for test in tests:
        found = [n for n in nodes if n.label and test(n)]
        if found:
            return found
    return []


def wait_for(label, nth=0, timeout=30):
    deadline = time.time() + timeout
    while True:
        found = matches(screen(), label)
        if found:
            return found[nth]
        if time.time() > deadline:
            raise RuntimeError(f'"{label}" did not appear within {timeout}s')
        pause(1)


def wait_gone(label, timeout=60):
    deadline = time.time() + timeout
    while matches(screen(), label):
        if time.time() > deadline:
            raise RuntimeError(f'"{label}" did not go away within {timeout}s')
        pause(1)


# ------------------------------------------------------------------- actions

def tap_at(x, y):
    shell(f'input tap {x} {y}')


def tap(label, nth=0, timeout=30, after=1.2):
    node = wait_for(label, nth, timeout)
    log(f'tap "{label}"')
    tap_at(*node.centre)
    pause(after)


def hide_keyboard():
    if 'mInputShown=true' in shell('dumpsys input_method', check=False):
        shell('input keyevent 4')
        pause(0.8)


def type_into(index, text):
    """Click the index-th text field on the screen (top to bottom) and type into it."""
    fields = [n for n in screen() if n.is_field]
    if index >= len(fields):
        raise RuntimeError(f'text field {index} not found ({len(fields)} on screen)')
    log(f'type into field {index}')
    tap_at(*fields[index].centre)
    pause(0.8)
    words = text.split(' ')
    for i, word in enumerate(words):
        shell('input text ' + shlex.quote(word))
        if i < len(words) - 1:
            shell('input keyevent 62')  # space
        pause(0.15)
    pause(0.5)


def swipe_up():
    shell('input swipe 540 1700 540 700 700')
    pause(1.5)


def sync_icon():
    """The cloud icon sits just left of the Log out button. Its name is only the badge number."""
    nodes = screen()
    logout = matches(nodes, 'Log out')
    if not logout:
        return None, False
    out = logout[0]
    badge = any(n.label.isdigit() and abs(n.top - out.top) < 30 for n in nodes)
    return (out.left - 63, out.centre[1]), badge  # where to tap, and whether changes are waiting


def go_offline():
    log('network off')
    for command in ('cmd connectivity airplane-mode enable', 'svc wifi disable', 'svc data disable'):
        shell(command, check=False)


def go_online():
    log('network on')
    for command in ('cmd connectivity airplane-mode disable', 'svc wifi enable', 'svc data enable'):
        shell(command, check=False)


def tab(name):
    tap(name, nth=-1)  # the bottom bar is the last match on screen
    pause(1)


def add_card(front, back, look_up=False):
    tap('Add card')
    wait_for('Look up', timeout=15)  # the card form is open
    type_into(0, front)
    if look_up:
        tap('Look up')
        wait_for('Use as answer', timeout=40)
        pause(3.5)  # time to read the definition
        tap('Use as answer')
    else:
        type_into(1, back)
    hide_keyboard()
    pause(1)
    tap('Add card', nth=-1)  # the form's button; the app bar says "New card"
    wait_gone('Look up', timeout=20)  # the form closes and the deck is back
    pause(1.5)


# -------------------------------------------------------------------- scenes

def scene_account():
    wait_for('Log in', timeout=60)
    pause(4)
    tap('Create account')
    wait_for('I already have an account', timeout=15)  # the text fields have no label of their own
    pause(1.5)
    type_into(0, f'demo.{int(time.time())}@example.com')
    type_into(1, PASSWORD)
    type_into(2, PASSWORD)
    hide_keyboard()
    pause(1)
    tap('Create account', nth=-1)  # the app bar title comes first, the button last
    wait_for('Study due cards', timeout=60)
    pause(4)


def scene_cards():
    tab('Decks')
    pause(2)
    tap('New deck')
    wait_for('Create deck', timeout=15)
    type_into(0, 'Vocabulary')
    type_into(1, 'Words to remember')
    hide_keyboard()
    pause(1)
    tap('Create deck')
    pause(2)
    tap('Vocabulary')
    wait_for('Add card', timeout=15)
    pause(1.5)
    add_card('apple', '', look_up=True)
    add_card('Capital of France', 'Paris')
    add_card('Two plus two', 'Four')
    pause(3)


def scene_study():
    tab('Dashboard')
    pause(3)
    tap('Study due cards')
    wait_for('Show answer', timeout=20)
    for rating in ('Good', 'Again', 'Easy'):
        pause(2.5)
        tap('Show answer')
        pause(2.5)
        tap(rating)
    wait_for('Session complete', timeout=20)
    pause(5)
    tap('Done')
    pause(2)


def scene_stats():
    pause(4)  # the dashboard, with the streak and the heatmap
    swipe_up()
    pause(3)
    tab('Stats')
    pause(5)
    swipe_up()
    pause(4)


def scene_offline():
    tab('Decks')
    pause(1)
    tap('Vocabulary')
    wait_for('Add card', timeout=15)
    go_offline()
    wait_for('You are offline', timeout=60)
    pause(4)
    add_card('Added offline', 'Saved on this device')
    pause(2)
    shell('input keyevent 4')  # back to the deck list
    pause(1.5)
    tab('Dashboard')
    pause(2)
    point, waiting = sync_icon()
    if point is None or not waiting:
        raise RuntimeError('the cloud icon should show a waiting change')
    log('tap the cloud icon (changes waiting)')
    tap_at(*point)
    pause(4)


def scene_online():
    go_online()
    wait_gone('You are offline', timeout=90)
    pause(2)
    deadline = time.time() + 120
    while True:  # the badge number goes away once everything is uploaded
        point, waiting = sync_icon()
        if point is not None and not waiting:
            break
        if time.time() > deadline:
            raise RuntimeError('the waiting change was not synced within 120s')
        pause(2)
    pause(3)
    log('tap the cloud icon (all synced)')
    tap_at(*point)
    pause(4)


def scene_delete():
    tab('Decks')
    pause(2.5)
    tap('Show menu')
    tap('Delete')
    wait_for('Delete deck?', timeout=15)
    pause(3)
    tap('Delete')
    pause(4)


SCENES = [
    ('01_account', scene_account),
    ('02_cards', scene_cards),
    ('03_study', scene_study),
    ('04_stats', scene_stats),
    ('05_offline', scene_offline),
    ('06_online', scene_online),
    ('07_delete', scene_delete),
]


# ---------------------------------------------------------------- recording

def record(name, play):
    log(f'=== scene {name}')
    remote = f'/sdcard/{name}.mp4'
    recorder = subprocess.Popen(
        ['adb', 'shell', 'screenrecord', '--size', '720x1600', '--bit-rate', '4000000',
         '--time-limit', '170', remote],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    pause(2)
    try:
        play()
        pause(1)
    finally:
        shell('pkill -2 screenrecord', check=False)
        try:
            recorder.wait(timeout=30)
        except subprocess.TimeoutExpired:
            recorder.kill()
        pause(1.5)
        adb('pull', remote, f'{CLIPS}/{name}.mp4', check=False)


def save_debug(name):
    os.makedirs(DEBUG, exist_ok=True)
    with open(f'{DEBUG}/{name}.png', 'wb') as f:
        f.write(adb('exec-out', 'screencap', '-p', check=False, binary=True))
    with open(f'{DEBUG}/{name}.xml', 'w') as f:
        f.write(adb('exec-out', 'uiautomator', 'dump', '/dev/tty', check=False, timeout=60))
    with open(f'{DEBUG}/{name}_logcat.txt', 'w') as f:
        f.write(adb('logcat', '-d', '-t', '300', '-s', 'flutter:*', 'AndroidRuntime:*', check=False))


def prepare():
    os.makedirs(CLIPS, exist_ok=True)
    if len(PASSWORD) < 6:
        sys.exit('Set the TEST_PASSWORD secret to a password of at least 6 characters.')
    adb('wait-for-device')
    log('installing the app')
    adb('install', '-r', APK, timeout=300)
    # Calm the system down so nothing covers the app.
    shell('input keyevent 82', check=False)
    shell('settings put global hide_error_dialogs 1', check=False)
    shell('settings put global stay_on_while_plugged_in 7', check=False)
    shell('cmd overlay enable com.android.internal.systemui.navbar.gestural', check=False)
    pause(3)
    shell(f'monkey -p {PACKAGE} -c android.intent.category.LAUNCHER 1')
    pause(5)


def main():
    prepare()
    for name, play in SCENES:
        try:
            record(name, play)
        except Exception as error:  # keep the evidence, then stop
            log(f'FAILED in {name}: {error}')
            save_debug(name)
            sys.exit(1)
    log('all scenes recorded')


if __name__ == '__main__':
    main()
