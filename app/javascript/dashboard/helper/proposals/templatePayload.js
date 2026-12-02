// `position` is a non-null integer column that defaults to 0, so a blank input
// must be sent as 0 and not as null (which the database rejects).
const toPosition = value => {
  if (value === '' || value === null || value === undefined) return 0;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? 0 : parsed;
};

// The API expects a snake_case body nested under `proposal_template`.
export const buildTemplatePayload = form => ({
  proposal_template: {
    name: form.name,
    kind: form.kind,
    body: form.body || null,
    active: Boolean(form.active),
    position: toPosition(form.position),
  },
});
