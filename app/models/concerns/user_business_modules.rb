# User associations for the EIXO calendar and consultations modules.
module UserBusinessModules
  extend ActiveSupport::Concern

  included do
    has_many :calendar_connections, dependent: :destroy_async
    has_many :assigned_calendar_events, class_name: 'CalendarEvent', foreign_key: :assigned_to_id, dependent: :nullify,
                                        inverse_of: :assigned_to

    has_many :consultations, class_name: 'Consultation', foreign_key: :professional_id, dependent: :nullify,
                             inverse_of: :professional
    has_many :created_consultations, class_name: 'Consultation', foreign_key: :created_by_id, dependent: :nullify,
                                     inverse_of: :created_by

    # CRM tasks outlive their people: a deleted agent's tasks stay, unassigned.
    has_many :assigned_crm_tasks, class_name: 'CrmTask', foreign_key: :assignee_id, dependent: :nullify, inverse_of: :assignee
    has_many :created_crm_tasks, class_name: 'CrmTask', foreign_key: :created_by_id, dependent: :nullify, inverse_of: :created_by
    has_many :crm_goals, dependent: :destroy_async
  end
end
