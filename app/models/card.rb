# frozen_string_literal: true
# typed: strict

class Card < ApplicationRecord
  belongs_to :user,  touch: true
  has_many :payments, -> { order(created_at: :desc) }, dependent: :nullify

  before_create :generate_public_id

  broadcasts_refreshes

  scope :unexpired, -> {
    today = Date.current
    where(year: today.year.succ..).or(where(year: today.year, month: today.month..))
  }

  #: -> String
  def to_param
    public_id
  end

  #: -> bool
  def expired? = Date.new(year, month).end_of_month < Date.current

  private

  #: -> void
  def generate_public_id
    self.public_id = "card_#{SecureRandom.uuid}"
  end
end
