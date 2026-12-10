# Builds the EMV "BR Code" payload (the Pix copia-e-cola string) that a payer
# scans or pastes into their bank app. See the Banco Central BR Code spec.
class Pix::BrCode
  PAYLOAD_FORMAT = '01'.freeze
  POINT_OF_INITIATION = '12'.freeze
  MERCHANT_CATEGORY_CODE = '0000'.freeze
  TRANSACTION_CURRENCY = '986'.freeze
  COUNTRY_CODE = 'BR'.freeze
  GUI = 'br.gov.bcb.pix'.freeze
  STATIC_TXID = '***'.freeze
  MAX_TXID_LENGTH = 25

  # Who receives the payment: the Pix key plus the merchant name and city
  # printed in the payer bank app.
  Receiver = Struct.new(:key, :name, :city, keyword_init: true)

  def initialize(receiver:, amount: nil, txid: nil, description: nil)
    @key = receiver.key.to_s.strip
    @name = receiver.name.to_s
    @city = receiver.city.to_s
    @amount = amount
    @txid = txid.to_s
    @description = description.to_s
  end

  def payload
    body = [
      field('00', PAYLOAD_FORMAT),
      point_of_initiation_field,
      merchant_account_information,
      field('52', MERCHANT_CATEGORY_CODE),
      field('53', TRANSACTION_CURRENCY),
      amount_field,
      field('58', COUNTRY_CODE),
      field('59', normalize_text(@name, 25)),
      field('60', normalize_text(@city, 15)),
      additional_data_field
    ].join

    body + crc_field(body)
  end

  private

  # A real txid identifies one specific charge, so the code is marked
  # single-use ("12"). Without a txid the payload falls back to the static
  # "***" identifier, which denotes a reusable code; emitting "12" there is
  # contradictory and makes some wallets refuse a second read.
  def point_of_initiation_field
    return '' if @txid.blank?

    field('01', POINT_OF_INITIATION)
  end

  def merchant_account_information
    fields = field('00', GUI) + field('01', @key)
    fields += field('02', normalize_text(@description, 72)) if @description.present?
    field('26', fields)
  end

  def amount_field
    return '' if @amount.nil? || @amount.to_d.zero?

    field('54', format('%.2f', @amount.to_d))
  end

  def additional_data_field
    field('62', field('05', normalized_txid))
  end

  def normalized_txid
    sanitized = @txid.gsub(/[^A-Za-z0-9]/, '')[0, MAX_TXID_LENGTH]
    sanitized.presence || STATIC_TXID
  end

  def field(id, value)
    value = value.to_s
    "#{id}#{value.bytesize.to_s.rjust(2, '0')}#{value}"
  end

  def normalize_text(value, max_length)
    text = ActiveSupport::Inflector.transliterate(value)
    text = text.gsub(/[^A-Za-z0-9 ]/, ' ').squeeze(' ').strip.upcase
    text[0, max_length]
  end

  def crc_field(payload)
    # The checksum covers the payload plus the "6304" tag and length.
    "6304#{crc16("#{payload}6304")}"
  end

  def crc16(data)
    crc = 0xFFFF
    data.each_byte do |byte|
      crc ^= byte << 8
      8.times do
        crc = crc.anybits?(0x8000) ? ((crc << 1) ^ 0x1021) : (crc << 1)
        crc &= 0xFFFF
      end
    end
    crc.to_s(16).upcase.rjust(4, '0')
  end
end
