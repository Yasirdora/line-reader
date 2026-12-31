// Runs inside Apple's /usr/bin/osascript. Reads one JSON job file and answers with one line of JSON.
// The app never builds this script from the text: text arrives only as data in the job file.
ObjC.import('AVFoundation');

function readJob(path) {
  const text = $.NSString.stringWithContentsOfFileEncodingError($(path), $.NSUTF8StringEncoding, null);
  if (text.isNil()) throw new Error('job file not readable');
  return JSON.parse(text.js);
}

function listVoices() {
  const all = $.AVSpeechSynthesisVoice.speechVoices;
  const voices = [];
  for (let i = 0; i < all.count; i++) {
    const v = all.objectAtIndex(i);
    voices.push({ id: v.identifier.js, name: v.name.js, language: v.language.js, quality: Number(v.quality) });
  }
  return { ok: true, voices: voices };
}

function wait(seconds) {
  $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(seconds));
}

function speak(job) {
  const voice = $.AVSpeechSynthesisVoice.voiceWithIdentifier($(job.voice));
  if (voice.isNil()) return { ok: false, error: 'voice-unavailable' };

  let file = null, frames = 0, rate = 0, finished = 0, failure = null;
  for (const piece of job.pieces) {
    const utterance = $.AVSpeechUtterance.speechUtteranceWithString($(piece.text));
    utterance.voice = voice;
    utterance.rate = $.AVSpeechUtteranceDefaultSpeechRate * piece.speed;
    utterance.pitchMultiplier = piece.pitch;
    utterance.volume = piece.volume;

    let ended = false, format = null;
    const synthesizer = $.AVSpeechSynthesizer.alloc.init;
    synthesizer.writeUtteranceToBufferCallback(utterance, (buffer) => {
      const count = buffer.frameLength;
      if (!count) { ended = true; return; }
      format = buffer.format;
      if (file === null) {
        rate = Number(format.sampleRate);
        file = $.AVAudioFile.alloc.initForWritingSettingsCommonFormatInterleavedError(
          $.NSURL.fileURLWithPath($(job.output)), format.settings, format.commonFormat, format.isInterleaved, null);
        if (file.isNil()) { failure = 'output-not-writable'; ended = true; return; }
      }
      if (failure) return;
      file.writeFromBufferError(buffer, null);
      frames += Number(count);
    });

    const deadline = Date.now() + 30000;
    while (!ended && Date.now() < deadline) wait(0.02);
    if (failure) return { ok: false, error: failure };
    if (!ended) return { ok: false, error: 'timed-out', finished: finished };
    if (format === null) return { ok: false, error: 'no-audio', finished: finished };
    finished += 1;

    if (piece.pause > 0) {
      const length = Math.round(piece.pause * rate);
      const silence = $.AVAudioPCMBuffer.alloc.initWithPCMFormatFrameCapacity(format, length);
      silence.frameLength = length;
      file.writeFromBufferError(silence, null);
      frames += length;
    }
  }
  return { ok: true, voice: voice.identifier.js, finished: finished, seconds: frames / rate, sampleRate: rate };
}

function run(argv) {
  let answer;
  try {
    const job = readJob(argv[0]);
    answer = job.action === 'list' ? listVoices() : speak(job);
  } catch (error) {
    answer = { ok: false, error: String(error) };
  }
  return JSON.stringify(answer);
}
