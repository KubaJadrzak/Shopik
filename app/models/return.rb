# frozen_string_literal: true
# typed: strict

class Return < ApplicationRecord
  FAILED_STATES = %w[rejected refused].freeze #: Array[String]

  belongs_to :order, touch: true
  has_many :return_items, foreign_key: :return_id, inverse_of: :order_return, dependent: :destroy
  has_many :order_items, through: :return_items

  before_create :generate_public_id

  # Any state Shopik doesn't know counts as unfinished, so that it never frees the items of a refund that may still happen.
  scope :unfinished, -> { where.not(state: ['executed', *FAILED_STATES]) }

  #: -> String
  def to_param
    public_id
  end

  #: -> ::Payment?
  def payment = order&.executed_payment

  #: -> bool
  def executed? = state == 'executed'

  #: -> bool
  def failed? = FAILED_STATES.include?(state)

  #: -> bool
  def unfinished? = !executed? && !failed?

  #: -> bool
  def unconfirmed? = state == 'unconfirmed'

  private

  #: -> void
  def generate_public_id
    self.public_id = "ret_#{SecureRandom.uuid}"
  end
end
