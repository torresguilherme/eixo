# One commercial condition of the company. It is known by what its revisions say: at most one in
# force (published) and at most one being worked on; the others are its history.
class CommercialRule < ApplicationRecord
  belongs_to :account
  has_many :revisions, class_name: 'CommercialRuleRevision', dependent: :destroy

  def published
    revisions.detect(&:published?)
  end

  def working
    revisions.detect(&:working?)
  end

  # What the screens show first: the change being worked on, else what is in force, else the last.
  def current
    working || published || revisions.max_by(&:number)
  end
end
