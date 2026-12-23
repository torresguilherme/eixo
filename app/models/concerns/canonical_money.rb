# Money arrives from the API as a decimal string with a dot ("1500.50") or as a number.
# Rails would otherwise read "1.500,00" as 1.5 and "R$ 10" as 0 and save the wrong amount
# without a word, so any other text is refused before it is cast.
module CanonicalMoney
  extend ActiveSupport::Concern

  FORMAT = /\A-?\d{1,12}(\.\d{1,2})?\z/

  class_methods do
    def canonical_money(*attributes)
      validate do
        attributes.each do |attribute|
          raw = read_attribute_before_type_cast(attribute)
          next unless raw.is_a?(String)
          next if raw.strip.match?(FORMAT)

          errors.add(attribute, I18n.t('money.invalid_format'))
        end
      end
    end
  end
end
