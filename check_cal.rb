CalendarEvent.order(:id).each do |e|
  puts "RESULT event id=#{e.id} title=#{e.title} start=#{e.starts_at} end=#{e.ends_at} account=#{e.account_id} assigned=#{e.assigned_to_id.inspect} status=#{e.status} kind=#{e.kind}"
end
puts "RESULT total=#{CalendarEvent.count}"
puts "RESULT columns=#{CalendarEvent.column_names.inspect}"
