module Enterprise::Whatsapp::Providers::BaseService
  attr_reader :last_error

  def process_response(response, message)
    @last_error = nil
    super
  end

  def handle_error(response, message)
    @last_error = parsed_error(response)
    super
  end

  private

  def parsed_error(response)
    parsed_response = response.parsed_response
    error = parsed_response['error'] if parsed_response.is_a?(Hash)
    # Meta's Cloud API nests the error as an object, but providers such as Evolution
    # return a plain string ("Bad Request"); treat anything else as no structured error.
    error = {} unless error.is_a?(Hash)
    {
      code: error['code'],
      title: error['error_user_title'].presence || error['title'],
      message: error['error_user_msg'].presence || error.dig('error_data', 'details').presence || error['message'].presence
    }.compact_blank.presence
  end
end
