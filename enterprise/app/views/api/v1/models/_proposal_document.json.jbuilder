json.id proposal_document.id
json.account_id proposal_document.account_id
json.proposal_id proposal_document.proposal_id
json.proposal_template_id proposal_document.proposal_template_id
json.contact_id proposal_document.contact_id
json.deal_id proposal_document.deal_id
json.name proposal_document.name
json.kind proposal_document.kind
json.content proposal_document.content
json.file_url proposal_document.file.attached? ? url_for(proposal_document.file) : nil
json.file_filename proposal_document.file.attached? ? proposal_document.file.filename.to_s : nil
json.file_content_type proposal_document.file.attached? ? proposal_document.file.content_type : nil
json.file_byte_size proposal_document.file.attached? ? proposal_document.file.byte_size : nil
json.created_at proposal_document.created_at.to_i
json.updated_at proposal_document.updated_at.to_i
