#!/usr/bin/env python3
"""The trailer: what is filmed, how long each picture stands, and what is heard under it.

    python3 tools/trailer.py film  [NAME …]      films the shots in full HD (tests/film.gd)
    python3 tools/trailer.py sheet [NAME …]      lays pictures of them side by side, to look at
    python3 tools/trailer.py cut                 joins them: dist/trailer/HELIOTROPE_trailer.mp4
    python3 tools/trailer.py sound               only what is heard, once more, under the same pictures

    -s 640x360 -e 3    small, and only every third picture: enough to see whether it is any good
    -j 4               so many shots at the same time

Every hour plays its own song, and every cut lies on a beat of it. What is struck and what is said
comes from the films; the music is laid underneath here, straight from the songs, so it never jumps.

It is all played in the real game. Only somebody stands beside the table and hands the ball to the
thing that is meant to be seen (tests/stagehand.gd).

Needs Godot, ffmpeg, numpy and a display (xvfb-run will do). Without a graphics card one picture in
full HD takes a third of a second.
"""
import argparse, os, re, shlex, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FPS, RATE = 60, 48000
SONGS = {n: (float(b), int(float(k))) for n, b, k in re.findall(r'"(\w+)": \[([\d.]+), ([\d.]+), \[', open(ROOT + '/src/sound.gd').read())} | {'': (60.0, 1)}

# A section is a song, the beat of it to begin with, and its shots ('' is no song at all, and a beat is a
# second). A shot is a name, how many beats it stands, and what tests/film.gd is told. Besides that:
#   turn=T    one hour becomes the next, and it does so at T of that game: the ring starts exactly
#             where the section does, and the shot so many beats of the last song before it (early=)
#   lead= tail=   seconds in which it can be heard before and after it is seen      fx=   and how loud (dB)
#   hush=1    nothing it says in this shot is heard        hush=save,skill   neither of these is
PLAN = []


def section(song, beat, *shots):
    PLAN.append((song, beat, [(n, b, dict(a.split('=', 1) for a in shlex.split(args))) for n, b, args in shots]))


MINE = ('turn', 'early', 'lead', 'tail', 'fx', 'hush')
exec(open(os.path.join(ROOT, 'tools', 'trailer_plan.py')).read())


def timeline():
    """[(name, first picture, pictures, beat of the song, of the one before, options)], [(song, beat, from, to)]"""
    shots, songs, at = [], [], 0.0
    for song, beat, plan in PLAN:
        b, before = 60 / SONGS[song][0], (songs[-1] if songs else None)
        begin, end = at, at + b * sum(n for _, n, _ in plan)
        for i, (name, n, o) in enumerate(plan):
            o, start, was = dict(o), at, None
            if 'turn' in o:
                early = float(o.get('early', 1)) * 60 / SONGS[before[0]][0]
                start, o['from'] = begin - early, '%.4f' % (float(o['turn']) - early)
                was = before[1] + (start - before[2]) * SONGS[before[0]][0] / 60
            shots.append([name, start, beat + (start - begin) / b, was, o])
            at += n * b
        songs.append((song, beat, begin, end))
    out = []
    for i, (name, start, beat, was, o) in enumerate(shots):
        stop = shots[i + 1][1] if i + 1 < len(shots) else at
        first = round(start * FPS)
        out.append((name, first, round(stop * FPS) - first, beat, was, o))
    return out, songs


# ------------------------------------------------------------------------------------- filming
def stage(size):
    """the same project with another window: while it films, Godot does not listen to --resolution"""
    d = tempfile.mkdtemp(prefix='trailer-')
    for f in ('.godot', 'assets', 'shaders', 'src', 'tests', 'main.tscn', 'icon.svg', 'icon.svg.import'): os.symlink(os.path.join(ROOT, f), os.path.join(d, f))
    p = open(ROOT + '/project.godot').read()
    for k, v in zip(('width', 'height'), size): p = re.sub(r'(window/size/window_%s_override)=\d+' % k, r'\1=%d' % v, p)
    open(d + '/project.godot', 'w').write(p)
    return d


def film(shot, d, every, threads):
    name, _, n, beat, was, o = shot
    a = {'music': '0', 'voice': 'off', 'log': '1', 'words': 'none', 'lead': '0.15', 'tail': '0.6'} | {k: v for k, v in o.items() if k not in MINE or k in ('lead', 'tail')}
    a |= {'secs': '%.5f' % (n / FPS), 'every': str(every), 'beat': '%.3f' % beat if was is None else '%.3f/%.3f' % (was, beat)}
    out = os.path.join(OUT, name)
    r = subprocess.run(['godot', '--path', d, '--write-movie', out + '.avi', '--fixed-fps', str(FPS // every), '--script', 'tests/film.gd', '--', '--test', *('%s=%s' % x for x in a.items())],
                       stdout=open(out + '.log', 'w'), stderr=subprocess.STDOUT, env=dict(os.environ, LP_NUM_THREADS=str(threads)))
    log = open(out + '.log').read()
    bad = [l for l in log.split('\n') if re.search(r'SCRIPT ERROR|Parse Error|USER ERROR', l)]
    print('%-12s %4d pictures  %s' % (name, n // every, 'ok' if 'CLIP' in log and not bad and not r.returncode else 'FAILED ' + ' | '.join(bad[:2])), flush=True)


def clip(name):
    """how many pictures of nothing there are in front, and how many of something"""
    m = re.search(r'CLIP boot=(\d+) lead=(\d+) frames=(\d+) tail=(\d+)', open(os.path.join(OUT, name + '.log')).read())
    return [int(x) for x in m.groups()]


# ------------------------------------------------------------------------------------- looking
def sheet(shots, every, wide=380, most=7):
    from PIL import Image, ImageDraw
    rows = []
    for name, first, n, *_ in shots:
        boot, lead, k, _ = clip(name)
        at = [round(i * (k - 1) / (most - 1)) for i in range(most)]
        w, h = [int(x) for x in subprocess.check_output(['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'stream=width,height', '-of', 'csv=p=0', os.path.join(OUT, name + '.avi')]).split(b',')]
        h = wide * h // w // 2 * 2
        raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(OUT, name + '.avi'), '-vf', "select='%s',scale=%d:%d" % ('+'.join('eq(n,%d)' % (boot + lead + i) for i in at), wide, h), '-vsync', '0', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True).stdout
        pics = np.frombuffer(raw, np.uint8).reshape(-1, h, wide, 3)
        row = Image.fromarray(np.concatenate(list(pics), axis=1))
        for i, x in enumerate(at): ImageDraw.Draw(row).text((i * wide + 5, 3), '%s %.2f' % (name if i == 0 else '', x * every / FPS), fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
        rows.append(row)
    for i in range(0, len(rows), 7):
        part = rows[i:i + 7]
        o = Image.new('RGB', (part[0].width, sum(r.height for r in part)))
        for j, r in enumerate(part): o.paste(r, (0, sum(q.height for q in part[:j])))
        o.save(os.path.join(OUT, 'sheet_%d.jpg' % (i // 7)), quality=87)
        print(os.path.join(OUT, 'sheet_%d.jpg' % (i // 7)))


# ------------------------------------------------------------------------------------- joining
def sound(file):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', file, '-vn', '-f', 'f32le', '-ac', '2', '-ar', str(RATE), '-'], capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def ramp(n): return (np.sin(np.linspace(0, np.pi / 2, max(n, 1))) ** 2)[:, None].astype(np.float32)
def db(x): return 10 ** (x / 20)


def speech(x):
    """what of a sound lies where a voice lies"""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    lies = 1 / (1 + (500 / np.maximum(f, 1)) ** 6) / (1 + (f / 4200) ** 6)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * lies[:, None], len(x), axis=0).astype(np.float32)


def mix(shots, songs, every):
    whole = shots[-1][1] + shots[-1][2]
    N = whole * RATE // FPS
    struck, spoken, music = (np.zeros((N + RATE * 5, 2), np.float32) for _ in range(3))
    said = []
    for name, first, n, _, _, o in shots:
        boot, lead, _, tail = clip(name)
        a = sound(os.path.join(OUT, name + '.avi'))[boot * every * RATE // FPS:]
        lead, tail = lead * every / FPS, tail * every / FPS
        a = a[:round((lead + n / FPS + tail) * RATE)]
        up, down = min(round(lead * RATE), len(a)), min(round(tail * RATE), len(a))
        if up: a[:up] *= ramp(up)
        if down: a[-down:] *= ramp(down)[::-1]
        at = round((first / FPS - lead) * RATE)
        if at < 0: a, at = a[-at:], 0
        struck[at:at + len(a)] += a[:len(struck) - at] * db(float(o.get('fx', 0)))
        hush, told = o.get('hush', '').split(','), set()
        if hush == ['1']: continue
        for t, w in re.findall(r'SAY +([-\d.]+) +(\w+)', open(os.path.join(OUT, name + '.log')).read()):
            if -0.05 <= float(t) < n / FPS and w not in hush and w not in told:        # (nor anything twice)
                said.append((first / FPS + float(t), w, name))
                told.add(w)
    talk = np.zeros(len(music), np.float32)
    for i, (t, w, name) in enumerate(said):
        v = sound(ROOT + '/assets/audio/voice/%s.ogg' % w)
        t1 = t + len(v) / RATE
        print('  %7.2f  %-10s %-10s %.2f s%s' % (t, name, w, len(v) / RATE, '   <- the next one interrupts it' if i + 1 < len(said) and said[i + 1][0] < t1 - 0.15 else ''))
        at = round(t * RATE)
        spoken[at:at + len(v)] += v[:len(spoken) - at] * db(7.5)
        talk = np.maximum(talk, np.interp(np.arange(len(talk)) / RATE, [t - 0.10, t + 0.05, t1 - 0.45, t1 + 0.15], [0, 1, 1, 0]).astype(np.float32))
    for i, (song, beat, t0, t1) in enumerate(songs):
        if not song: continue
        bpm, beats = SONGS[song]
        parts = [sound(f) for f in (ROOT + '/assets/audio/music/%s_%s.ogg' % (song, s) for s in ('all', 'bed', 'body', 'voice')) if os.path.exists(f)]
        loop = sum(p[:min(map(len, parts))] for p in parts)
        a, b = round(t0 * RATE), round(t1 * RATE) + (RATE * 2 if i + 1 == len(songs) else round(0.05 * RATE))
        m = loop[(np.arange(b - a) + round(beat * 60 / bpm * RATE)) % len(loop)].copy()
        m[:240] *= ramp(240)
        if i + 1 < len(songs): m[-round(0.05 * RATE):] *= ramp(round(0.05 * RATE))[::-1]
        music[a:b] += m[:len(music) - a] * db(-1)
    # When somebody talks the band steps back, most of all where a voice lies: that way a speech recogniser
    # understands it as well as with no music at all
    talk = talk[:, None]
    music, struck = (x - speech(x) * 0.5 * talk for x in (music, struck))
    return (music * (1 - 0.72 * talk) + struck * (1 - 0.65 * talk) + spoken)[:N]


def cover(shots, to):
    """the picture on the box: a film that comes out of the dark is a black square in every folder"""
    name, _, n, *_ = shots[-1]
    boot, lead, k, _ = clip(name)
    pic = os.path.join(OUT, 'cover.jpg')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', os.path.join(OUT, name + '.avi'), '-vf', "select='eq(n,%d)',scale=in_range=pc:out_range=pc" % (boot + lead + k // 2), '-frames:v', '1', '-q:v', '2', pic], check=True)
    tmp = to + '.tmp.mp4'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', to, '-i', pic, '-map', '0', '-map', '1', '-c', 'copy', '-disposition:v:1', 'attached_pic', '-movflags', '+faststart', tmp], check=True)
    os.replace(tmp, to)


def track(shots, songs, every):
    """the whole soundtrack, as ffmpeg takes it, and what is to become of it"""
    a = mix(shots, songs, every)
    a[-round(1.6 * RATE):] *= ramp(round(1.6 * RATE))[::-1]
    a.astype(np.float32).tofile(OUT + '/mix.f32')
    return ['-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', OUT + '/mix.f32'], ['-af', 'loudnorm=I=-14:TP=-1.2:LRA=11,aresample=%d' % RATE, '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', '-metadata', 'title=HELIOTROPE', '-shortest']


def resound(shots, songs, every):
    film, tmp = OUT + '/HELIOTROPE_trailer.mp4', OUT + '/sound.mp4'
    heard, how = track(shots, songs, every)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', film, *heard, '-map', '0:v:0', '-map', '1:a', '-c:v', 'copy', *how, tmp], check=True)
    os.replace(tmp, film)
    cover(shots, film)


def cut(shots, songs, size, every, crf):
    heard, how = track(shots, songs, every)
    to = OUT + '/HELIOTROPE_trailer.mp4'
    whole = (shots[-1][1] + shots[-1][2]) // every
    enc = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'yuv420p', '-s', '%dx%d' % size, '-r', str(FPS // every), '-i', '-', *heard,
        '-vf', 'fade=t=in:st=0.1:d=1.4,fade=t=out:st=%.3f:d=1.5' % (whole * every / FPS - 1.7),
        '-c:v', 'libx264', '-preset', 'slow', '-crf', str(crf), '-maxrate', '14M', '-bufsize', '28M', '-profile:v', 'high', '-pix_fmt', 'yuv420p',
        '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv', *how, to], stdin=subprocess.PIPE)
    for name, first, n, *_ in shots:
        boot, lead, k, _ = clip(name)
        want = (first + n) // every - first // every
        b = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(OUT, name + '.avi'), '-vf', 'trim=start_frame=%d:end_frame=%d,setpts=PTS-STARTPTS,scale=in_color_matrix=bt601:in_range=pc:out_color_matrix=bt709:out_range=tv,format=yuv420p' % (boot + lead, boot + lead + k),
            '-f', 'rawvideo', '-'], capture_output=True).stdout
        one = size[0] * size[1] * 3 // 2
        if len(b) // one != k: print(name, 'has', len(b) // one, 'pictures instead of', k)
        pics = [b[i * one:(i + 1) * one] for i in range(len(b) // one)]
        for i in range(want): enc.stdin.write(pics[min(i, len(pics) - 1)])
    enc.stdin.close()
    if enc.wait(): sys.exit('ffmpeg did not finish')
    cover(shots, to)
    print('%s   %.1f s, %.1f MB' % (to, whole * every / FPS, os.path.getsize(to) / 1e6))


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('what', choices=('plan', 'film', 'sheet', 'cut', 'sound'))
    p.add_argument('names', nargs='*')
    p.add_argument('-s', default='1920x1080')
    p.add_argument('-e', type=int, default=1)
    p.add_argument('-j', type=int, default=1)
    p.add_argument('-o', default=os.path.join(ROOT, 'dist', 'trailer'))
    p.add_argument('--crf', type=int, default=18)
    o = p.parse_args()
    OUT, size = os.path.abspath(o.o), tuple(int(x) for x in o.s.split('x'))
    os.makedirs(OUT, exist_ok=True)
    shots, songs = timeline()
    some = [s for s in shots if not o.names or any(s[0] == n or (n.endswith('*') and s[0].startswith(n[:-1])) for n in o.names)]
    if o.what == 'plan':
        for name, first, n, beat, was, opt in shots: print('%7.2f  %-12s %5.2f s   %s' % (first / FPS, name, n / FPS, ' '.join('%s=%s' % x for x in opt.items())))
        print('%7.2f  the end' % ((shots[-1][1] + shots[-1][2]) / FPS))
    elif o.what == 'film':
        d = stage(size)
        try:
            with ThreadPoolExecutor(o.j) as ex: list(ex.map(lambda s: film(s, d, o.e, max(1, os.cpu_count() // o.j)), some))
        finally: shutil.rmtree(d)
    elif o.what == 'sheet': sheet(some, o.e)
    elif o.what == 'sound': resound(shots, songs, o.e)
    else: cut(shots, songs, size, o.e, o.crf)
