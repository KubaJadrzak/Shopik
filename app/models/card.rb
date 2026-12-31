# frozen_string_literal: true
# typed: strict

class Card < PublicIdRecord
  belongs_to :user,  touch: true
  has_many :payments, -> { order(created_at: :desc) }, dependent: :nullify

  broadcasts_refreshes

  scope :unexpired, -> {
    today = Date.current
    where(year: today.year.succ..).or(where(year: today.year, month: today.month..))
  }

  #: -> bool
  def expired? = Date.new(year, month).end_of_month < Date.current

  private

  # @override
  #: -> String
  def public_id_prefix = 'card'
end
