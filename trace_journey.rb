begin
  Tracking::Journeys.new(Account.find(1)).as_json
rescue => e
  puts "RESULT class=#{e.class}"
  puts "RESULT msg=#{e.message}"
  puts e.backtrace.first(25).join("\n")
end
