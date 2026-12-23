// A sample answer may be written as plain text; the replay reads the JSON the model returns.
export const toRecording = text => {
  const answer = text.trim();
  if (!answer || answer.startsWith('{')) return answer;
  return JSON.stringify({ reply: answer, handoff: false });
};

// Back to what the person typed, unless the recording carries more than a reply.
export const fromRecording = recording => {
  try {
    const { reply, handoff, ...rest } = JSON.parse(recording);
    return typeof reply === 'string' &&
      !reply.includes('\n') &&
      handoff === false &&
      !Object.keys(rest).length
      ? reply
      : recording;
  } catch {
    return recording;
  }
};
