# frozen_string_literal: true
# typed: strict

class Card < ApplicationRecord
  belongs_to :user,  touch: true
  has_many :payments, -> { order(created_at: :desc) }, dependent: :nullify

  before_create :generate_public_id

  broadcasts_refreshes

  #: -> String
  def to_param
    public_id
  end

  private

  #: -> void
  def generate_public_id
    self.public_id = "card_#{SecureRandom.uuid}"
  end
end
