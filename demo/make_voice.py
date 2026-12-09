"""Turns demo/narration.json into one WAV file per scene, with Gemini text-to-speech.

Run on your own computer:  python3 demo/make_voice.py   (add --force to redo all scenes)

The API key is read from the GEMINI_API_KEY variable, or from ~/.gemini_keys/key.txt.
It is never written into the project. Only the narration text is sent to Google.
Output: demo/out/audio/<scene id>.wav
"""
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import wave

MODEL = os.environ.get('GEMINI_TTS_MODEL', 'gemini-3.8-flash-tts')
VOICE = os.environ.get('GEMINI_VOICE', 'Charon')  # a male voice
STYLE = 'Read this as a calm, clear and friendly narrator of an app demo video, at a steady pace:'
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out', 'audio')


def api_key():
    key = os.environ.get('GEMINI_API_KEY')
    if not key:
        with open(os.path.expanduser('~/.gemini_keys/key.txt')) as f:
            key = f.read()
    return key.strip()


def speak(text, key):
    url = f'https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent'
    body = {
        'contents': [{'parts': [{'text': f'{STYLE}\n\n{text}'}]}],
        'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {'voiceConfig': {'prebuiltVoiceConfig': {'voiceName': VOICE}}},
        },
    }
    request = urllib.request.Request(
        url, json.dumps(body).encode(),
        {'Content-Type': 'application/json', 'x-goog-api-key': key})
    for attempt in range(1, 6):
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                data = json.load(response)
            part = data['candidates'][0]['content']['parts'][0]['inlineData']
            return base64.b64decode(part['data']), part.get('mimeType', '')
        except urllib.error.HTTPError as error:
            if error.code in (429, 500, 503) and attempt < 5:
                wait = 20 * attempt
                print(f'  Google answered {error.code}; trying again in {wait}s')
                time.sleep(wait)
                continue
            raise SystemExit(f'Google answered {error.code}: {error.read()[:300].decode(errors="replace")}')
        except (KeyError, IndexError, AttributeError):
            if attempt < 3:  # sometimes the reply holds no audio; ask again
                print('  no audio in the reply; trying again')
                time.sleep(5)
                continue
            raise SystemExit('The reply had no audio: ' + json.dumps(data)[:300])


def save_wav(path, data, mime):
    """Google sends either a ready WAV file or raw 16-bit PCM (the rate is in the mime type)."""
    if data[:4] == b'RIFF':
        with open(path, 'wb') as f:
            f.write(data)
    else:
        rate = int(re.search(r'rate=(\d+)', mime).group(1))
        with wave.open(path, 'wb') as wav:
            wav.setnchannels(1)
            wav.setsampwidth(2)
            wav.setframerate(rate)
            wav.writeframes(data)
    with wave.open(path) as wav:
        return wav.getnframes() / wav.getframerate()


def main():
    force = '--force' in sys.argv
    os.makedirs(OUT, exist_ok=True)
    key = api_key()
    with open(os.path.join(HERE, 'narration.json')) as f:
        scenes = json.load(f)
    for scene in scenes:
        path = os.path.join(OUT, scene['id'] + '.wav')
        if os.path.exists(path) and not force:
            print(f'{scene["id"]}: already there (use --force to redo)')
            continue
        print(f'{scene["id"]}: asking Gemini ({VOICE})...')
        data, mime = speak(scene['text'], key)
        print(f'  saved {save_wav(path, data, mime):.1f} seconds')


if __name__ == '__main__':
    main()
