class RemoveWithdrawalReasonFromUsers < ActiveRecord::Migration[8.1]
  def change
    remove_column :users, :withdrawal_reason, :text
  end
end
