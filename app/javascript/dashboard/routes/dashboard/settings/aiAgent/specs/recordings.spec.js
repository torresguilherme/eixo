import { fromRecording, toRecording } from '../recordings';

describe('sample answers', () => {
  it('turns plain text into the answer the replay reads, and back', () => {
    const recording = toRecording('  Abrimos às 8h. ');
    expect(JSON.parse(recording)).toEqual({
      reply: 'Abrimos às 8h.',
      handoff: false,
    });
    expect(fromRecording(recording)).toBe('Abrimos às 8h.');
  });

  it('keeps a full recording exactly as written', () => {
    const full = '{"reply":"Oi","handoff":true}';
    expect(toRecording(full)).toBe(full);
    expect(fromRecording(full)).toBe(full);
    expect(toRecording('')).toBe('');
  });
});
