require 'rails_helper'

# Locale parity harness for the pt-BR localization effort (Etapa 0).
#
# Compares the target locale (pt_BR) against the base locale (en) for
# config/locales/en.yml vs config/locales/pt_BR.yml and surfaces:
#   - missing keys             (present in en, absent in pt_BR)
#   - orphan keys              (present in pt_BR, absent in en)
#   - placeholder mismatches
#   - plural form (`one`/`other`/...) mismatches
#
# Missing keys are asserted strictly: this spec is expected to stay red until the
# translation steps (Etapas 1-4) land. Orphans and placeholder mismatches are
# compared against the accepted baselines below, which document known
# pre-existing issues kept on purpose. Anything outside a baseline fails.
RSpec.describe 'Locale parity (en -> pt_BR)' do # rubocop:disable RSpec/DescribeClass
  let(:base) { load_locale('en') }
  let(:target) { load_locale('pt_BR') }

  # pt_BR-only keys kept by decision (removed from `en` and unused by the code).
  let(:accepted_orphans) do
    %w[
      conversations.unverified_contact_match.email
      conversations.unverified_contact_match.note
      conversations.unverified_contact_match.phone_number
      errors.whatsapp.calls.no_message
    ]
  end

  # Pre-existing pt_BR issue, out of scope for the translation steps.
  let(:accepted_placeholder_mismatches) do
    %w[public_portal.search.found_results.one]
  end

  def flatten(node, prefix = '')
    return { prefix => node } unless node.is_a?(Hash)

    node.each_with_object({}) do |(key, value), acc|
      path = prefix.empty? ? key.to_s : "#{prefix}.#{key}"
      acc.merge!(flatten(value, path))
    end
  end

  def load_locale(locale)
    path = Rails.root.join('config', 'locales', "#{locale}.yml")
    flatten(YAML.safe_load(path.read, aliases: true).fetch(locale))
  end

  def placeholders(value)
    value.to_s.scan(/%\{(\w+)\}/).flatten.sort
  end

  def plural_parents(keys)
    suffixes = %w[zero one two few many other]
    keys.each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |key, acc|
      parts = key.split('.')
      acc[parts[0..-2].join('.')] << parts.last if suffixes.include?(parts.last)
    end
  end

  def report(label, list)
    return '' if list.empty?

    "\n#{list.length} #{label}:\n#{list.join("\n")}"
  end

  it 'translates every key present in the base locale' do
    missing = base.keys.reject { |key| target.key?(key) }.sort
    expect(missing).to eq([]), report('key(s) missing in pt_BR', missing)
  end

  it 'has no orphan keys outside the accepted baseline' do
    orphans = target.keys.reject { |key| base.key?(key) }.sort
    expect(orphans).to eq(accepted_orphans.sort), report('orphan key(s)', orphans)
  end

  it 'keeps interpolated placeholders in sync with the base locale' do
    expected = accepted_placeholder_mismatches.sort
    mismatches = base.keys.select { |key| target.key?(key) }
                     .reject { |key| placeholders(base[key]) == placeholders(target[key]) }
                     .sort
    expect(mismatches).to eq(expected), report('placeholder mismatch key(s)', mismatches)
  end

  it 'keeps plural forms in sync with the base locale' do
    target_parents = plural_parents(target.keys)
    mismatches = plural_parents(base.keys).filter_map do |parent, suffixes|
      next unless target_parents.key?(parent)
      next if suffixes.sort == target_parents[parent].sort

      parent
    end.sort
    expect(mismatches).to eq([]), report('plural mismatch key(s)', mismatches)
  end
end
