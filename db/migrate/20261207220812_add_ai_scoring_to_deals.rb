class AddAiScoringToDeals < ActiveRecord::Migration[7.1]
  def change
    # AI lead scoring, computed from the deal itself (and the LLM summary). One score
    # per deal, written in place; the band is the qualitative bucket the UI shows.
    add_column :deals, :ai_score, :integer
    add_column :deals, :ai_score_band, :string
    add_column :deals, :ai_score_summary, :text
    add_column :deals, :ai_score_model, :string
    add_column :deals, :ai_scored_at, :datetime

    add_index :deals, [:account_id, :ai_score]
  end
end
