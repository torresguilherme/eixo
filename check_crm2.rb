d = Deal.find(119)
puts "RESULT deal119 status=#{d.status} stage=#{d.pipeline_stage&.name}"
ps = PipelineStage.find_by(name: 'E2E Stage')
puts "RESULT stage E2E id=#{ps&.id} prob=#{ps&.probability} pipeline=#{ps&.pipeline&.name} pos=#{ps&.position}"
