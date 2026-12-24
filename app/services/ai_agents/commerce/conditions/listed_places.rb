# A table with a column of places ("cidade", "bairro") says itself which row is of which place,
# whether or not the place is in the lists EIXO knows.
class AiAgents::Commerce::Conditions::ListedPlaces
  SHORTEST = 5
  COLUMN = /\A(?:cidade|bairro|municipio|regiao|localidade|local|zona)s?\b/

  def initialize(kase, values)
    @case = kase
    @values = values
  end

  def of(value)
    Array(value.row).find { |header, cell| cell.present? && AiAgents::TextMatch.normalize(header).match?(COLUMN) }&.last
  end

  # The rows of the same table the customer named, in the latest message that names any.
  def named(value)
    rows = places_beside(value)
    @case.said.lines.reverse_each do |message|
      found = rows.select { |place| AiAgents::TextMatch.contains?(message, place) }.presence || in_short(message, rows)
      return found if found.any?
    end
    rows.select { |place| @case.places.any? { |known| AiAgents::TextMatch.same?(known, place) } }
  end

  def here?(value)
    place = of(value)
    place.present? && named(value).include?(place)
  end

  # The customer named this one and no other: only then is its fee charged without asking.
  def only?(value)
    named(value) == [of(value)]
  end

  private

  # "Caxias", when a single row begins with it.
  def in_short(message, rows)
    first = rows.group_by { |place| AiAgents::TextMatch.tokens(place).first.to_s }
    first.select { |word, places| word.length >= SHORTEST && places.one? && AiAgents::TextMatch.contains?(message, word) }.values.flatten
  end

  def places_beside(value)
    @values.all.select { |other| other.row && other.source.title == value.source.title }.filter_map { |other| of(other) }.uniq
  end
end
