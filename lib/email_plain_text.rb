# frozen_string_literal: true

module EmailPlainText
  def self.from_html(html)
    fragment = Nokogiri::HTML.fragment(html)
    fragment.css('script, style').remove
    fragment.css('a[href]').each do |link|
      url = link['href']
      next unless url.match?(%r{\A(?:https?://|mailto:)}i) && link.text.strip != url

      link.add_next_sibling(Nokogiri::XML::Text.new(" (#{url})", fragment.document))
    end
    fragment.css('br, p, h1, h2, h3, h4, li, tr, blockquote').each do |node|
      node.add_next_sibling(Nokogiri::XML::Text.new("\n", fragment.document))
    end
    fragment.text.lines.map(&:strip).join("\n").gsub(/\n{3,}/, "\n\n").strip
  end
end
