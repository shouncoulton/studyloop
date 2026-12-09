"""Joins the screen recordings and the narration into one video (needs ffmpeg).

Run on your own computer after make_voice.py:  python3 demo/make_video.py [folder]

Expects <folder>/clips/<scene id>.mp4 (the "demo-clips" download from the
Record demo workflow) and <folder>/audio/<scene id>.wav. The folder defaults to
demo/out. For each scene the narration starts a moment after the clip starts. If the
narration is longer than the clip, the last picture is held until it ends.
Output: <folder>/StudyLoop_demo.mp4
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(HERE, 'out')
LEAD, TAIL = 0.5, 0.8  # seconds of quiet before and after the narration


def run(*command):
    subprocess.run(command, check=True, capture_output=True)


def duration(path):
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path],
        check=True, capture_output=True, text=True).stdout
    return float(out.strip())


def main():
    with open(os.path.join(HERE, 'narration.json')) as f:
        scenes = json.load(f)
    work = os.path.join(FOLDER, 'parts')
    os.makedirs(work, exist_ok=True)

    parts = []
    for scene in scenes:
        clip = os.path.join(FOLDER, 'clips', scene['id'] + '.mp4')
        audio = os.path.join(FOLDER, 'audio', scene['id'] + '.wav')
        for path in (clip, audio):
            if not os.path.exists(path):
                sys.exit(f'Missing {path}')
        clip_length, audio_length = duration(clip), duration(audio)
        total = max(clip_length, LEAD + audio_length + TAIL)
        part = os.path.join(work, scene['id'] + '.mp4')
        print(f'{scene["id"]}: clip {clip_length:.1f}s, narration {audio_length:.1f}s -> {total:.1f}s')
        run('ffmpeg', '-y', '-i', clip, '-i', audio, '-filter_complex',
            f'[0:v]fps=30,format=yuv420p,tpad=stop_mode=clone:stop_duration={total - clip_length + 0.2:.2f},'
            f'trim=duration={total:.2f},setpts=PTS-STARTPTS[v];'
            f'[1:a]aresample=44100,aformat=channel_layouts=stereo,adelay={int(LEAD * 1000)}|{int(LEAD * 1000)},'
            f'apad=whole_dur={total:.2f},atrim=duration={total:.2f}[a]',
            '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-crf', '23', '-preset', 'medium',
            '-c:a', 'aac', '-b:a', '128k', '-movflags', '+faststart', part)
        parts.append(part)

    listing = os.path.join(work, 'parts.txt')
    with open(listing, 'w') as f:
        f.write(''.join(f"file '{p}'\n" for p in parts))
    final = os.path.join(FOLDER, 'StudyLoop_demo.mp4')
    run('ffmpeg', '-y', '-f', 'concat', '-safe', '0', '-i', listing, '-c', 'copy', '-movflags', '+faststart', final)
    print(f'Done: {final} ({duration(final) / 60:.1f} minutes)')


if __name__ == '__main__':
    main()
