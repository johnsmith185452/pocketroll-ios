"""Regenerate POCKETROLL's original spring/stop sound; Python standard library only."""

import math
from pathlib import Path
import random
import struct
import wave

rate = 44100
duration = 0.09
random_source = random.Random(401)
samples = []
for index in range(round(rate * duration)):
    time = index / rate
    strike = math.exp(-time * 170) * (0.5 * math.sin(2 * math.pi * 1370 * time) + 0.3 * random_source.uniform(-1, 1))
    body = math.exp(-time * 70) * 0.15 * math.sin(2 * math.pi * 210 * time)
    stop_time = max(time - 0.026, 0)
    stop = 0 if time < 0.026 else 0.2 * math.exp(-stop_time * 240) * math.sin(2 * math.pi * 1850 * stop_time)
    value = max(-1, min(1, strike + body + stop))
    samples.append(struct.pack('<h', round(value * 32767)))

output = Path(__file__).resolve().parents[1] / 'PocketRoll/Resources/pocket-shutter.wav'
with wave.open(str(output), 'wb') as sound:
    sound.setnchannels(1)
    sound.setsampwidth(2)
    sound.setframerate(rate)
    sound.writeframes(b''.join(samples))
print(f'Wrote original {duration:.2f}s shutter sound: {output.name}')
