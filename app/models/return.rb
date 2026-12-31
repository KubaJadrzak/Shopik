# frozen_string_literal: true
# typed: strict

class Return < PublicIdRecord
  FAILED_STATES = %w[rejected refused].freeze #: Array[String]

  belongs_to :order, touch: true
  has_many :return_items, foreign_key: :return_id, inverse_of: :order_return, dependent: :destroy
  has_many :order_items, through: :return_items

  # Any state Shopik doesn't know counts as unfinished, so that it never frees the items of a refund that may still happen.
  scope :unfinished, -> { where.not(state: ['executed', *FAILED_STATES]) }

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

  # @override
  #: -> String
  def public_id_prefix = 'ret'
end
