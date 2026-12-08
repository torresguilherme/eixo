m = Message.find(99)
a = m.attachments.first
puts "RESULT content_type=#{m.content_type} status=#{m.status} external_error=#{m.external_error.inspect}"
puts "RESULT file_type=#{a.file_type} filename=#{a.file.filename} service=#{a.file.service_name rescue 'n/a'}"
puts "RESULT download_url=#{a.download_url}"
puts "RESULT host=#{Rails.application.routes.default_url_options.inspect}"
puts "RESULT storage=#{ActiveStorage::Blob.service.class.name}"
