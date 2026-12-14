#!/usr/bin/env node
/**
 * One-time local generator for ElevenLabs multilingual neural MP3 clips.
 * Reads ELEVENLABS_API_KEY from environment (never hardcoded or saved to disk).
 *
 * Usage:
 *   ELEVENLABS_API_KEY="sk_..." node tools/generate_elevenlabs_audio.mjs
 */

import fs from 'node:fs';
import path from 'node:path';

const API_KEY = (process.env.ELEVENLABS_API_KEY || '').trim();
if (!API_KEY) {
  console.error('Error: Set ELEVENLABS_API_KEY in your environment first.');
  console.error('Example: ELEVENLABS_API_KEY="sk_..." node tools/generate_elevenlabs_audio.mjs');
  process.exit(1);
}

// Default premade natural multilingual voice (Sarah - works on all ElevenLabs free accounts)
const VOICE_ID = process.env.ELEVENLABS_VOICE_ID || 'EXAVITQu4vr4xnSDxMaL';
const MODEL_ID = 'eleven_multilingual_v2';
const OUTPUT_FORMAT = 'mp3_44100_64';

// Top 7 demo categories (~8,504 chars across all 4 languages — fits cleanly under 10,000 free chars!)
const PRIORITY_CATEGORIES = (
  process.env.CATEGORIES ||
  'greetings,food,directions,travel,emergencies,shopping,social-conversations'
)
  .split(',')
  .map((s) => s.trim())
  .filter(Boolean);

const LANGS = ['en', 'es', 'fil', 'fr'];
const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), '..');
const DATA_DIR = path.join(ROOT, 'tools', 'seed', 'data');
const AUDIO_DIR = path.join(ROOT, 'audio');

function toAudioKey(text) {
  return text
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 80);
}

async function synthesize(text) {
  const url = `https://api.elevenlabs.io/v1/text-to-speech/${VOICE_ID}?output_format=${OUTPUT_FORMAT}`;
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'xi-api-key': API_KEY,
      'Content-Type': 'application/json',
      Accept: 'audio/mpeg',
    },
    body: JSON.stringify({
      text,
      model_id: MODEL_ID,
      voice_settings: {
        stability: 0.55,
        similarity_boost: 0.78,
        style: 0.15,
        use_speaker_boost: true,
      },
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`ElevenLabs HTTP ${res.status}: ${errText}`);
  }
  return Buffer.from(await res.arrayBuffer());
}

async function main() {
  const phrases = JSON.parse(
    fs.readFileSync(path.join(DATA_DIR, 'phrases.json'), 'utf8'),
  );
  const translations = {};
  for (const lang of LANGS) {
    translations[lang] = JSON.parse(
      fs.readFileSync(path.join(DATA_DIR, 'translations', `${lang}.json`), 'utf8'),
    );
  }

  const jobs = [];
  let totalChars = 0;

  for (const cat of PRIORITY_CATEGORIES) {
    const catPhrases = phrases.filter((p) => p.categoryId === cat);
    for (const p of catPhrases) {
      for (const lang of LANGS) {
        const text = (translations[lang]?.[p.slug]?.text || '').trim();
        if (!text) continue;
        const key = toAudioKey(text);
        if (!key) continue;
        const outPath = path.join(AUDIO_DIR, lang, `${key}.mp3`);
        if (fs.existsSync(outPath) && fs.statSync(outPath).size > 500) {
          continue; // Already generated
        }
        jobs.push({ lang, slug: p.slug, text, key, outPath });
        totalChars += text.length;
      }
    }
  }

  console.log(`Queued ${jobs.length} MP3 clips (${totalChars} chars total).`);
  if (jobs.length === 0) {
    console.log('All clips already exist in audio/!');
    return;
  }

  for (const lang of LANGS) {
    fs.mkdirSync(path.join(AUDIO_DIR, lang), { recursive: true });
  }

  let done = 0;
  for (const job of jobs) {
    const buf = await synthesize(job.text);
    fs.writeFileSync(job.outPath, buf);
    done++;
    if (done % 10 === 0 || done === jobs.length) {
      console.log(`[${done}/${jobs.length}] ${job.lang}/${job.key}.mp3 (${buf.length} bytes)`);
    }
    // Gentle 120ms pause to avoid ElevenLabs free-tier rate limits
    await new Promise((r) => setTimeout(r, 120));
  }

  console.log(`\nDone! Generated ${done} human-voiced MP3 clips in ${AUDIO_DIR}`);
}

main().catch((err) => {
  console.error('\nStopped:', err.message);
  process.exit(1);
});
