# frozen_string_literal: true
# typed: strict

class Return < PublicIdRecord
  FAILED_REFUND_STATES = %w[rejected failed refused].freeze #: Array[String]

  belongs_to :order, touch: true
  has_many :return_items, foreign_key: :return_id, inverse_of: :order_return, dependent: :destroy
  has_many :order_items, through: :return_items

  # Any state Shopik doesn't know counts as unfinished, so that it never frees the items of a refund that may still happen.
  scope :refund_unfinished, -> { where.not(refund_state: ['executed', *FAILED_REFUND_STATES]) }

  #: -> ::Payment?
  def payment = order&.executed_payment

  #: -> bool
  def refunded? = refund_state == 'executed'

  #: -> bool
  def refund_failed? = FAILED_REFUND_STATES.include?(refund_state)

  #: -> bool
  def refund_unfinished? = !refunded? && !refund_failed?

  private

  # @override
  #: -> String
  def public_id_prefix = 'ret'
end
