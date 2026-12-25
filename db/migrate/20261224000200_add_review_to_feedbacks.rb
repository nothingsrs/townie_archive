class AddReviewToFeedbacks < ActiveRecord::Migration[8.1]
  def change
    add_column :feedbacks, :status, :string, default: "open", null: false
    add_column :feedbacks, :note, :text
    add_index :feedbacks, :status
  end
end
