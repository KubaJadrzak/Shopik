# frozen_string_literal: true
# typed: strict

class Payment < PublicIdRecord
  SUCCESSFUL_STATES = %w[executed reversed refunded].freeze #: Array[String]
  # Espago leaves a charge in these states until the customer finishes paying, and ends it if they never do.
  WAITING_FOR_CUSTOMER_STATES = EspagoClient::Model::Charge::PENDING_STATES #: Array[String]
  FAILED_STATES = [*EspagoClient::Model::Charge::DECLINED_STATES, 'refused'].freeze #: Array[String]

  belongs_to :order, touch: true
  belongs_to :card, optional: true, touch: true
  has_many :requests
  has_many :responses

  delegate :user, to: :order

  scope :successful, -> { where(state: SUCCESSFUL_STATES) }

  # Any state Shopik doesn't know counts as unfinished, so that it never allows a second payment.
  scope :unfinished, -> { where.not(state: SUCCESSFUL_STATES + FAILED_STATES) }

  # Their charge can still change at Espago without Shopik doing anything.
  scope :should_be_checked, -> { unfinished.or(where(state: 'executed', settled_at: nil)) }

  enum :integration, %i[iframe secure_web_page iframe3 google_pay apple_pay saved_card]
  enum :payment_method, %i[card google_pay apple_pay saved_card], scopes: false, instance_methods: false
  enum :cof, %i[storing]
  enum :kind, %i[sale]

  class << self
    #: (String? state) -> Symbol
    def outcome_of(state)
      if SUCCESSFUL_STATES.include?(state)
        :success
      elsif FAILED_STATES.include?(state)
        :failure
      else
        :unfinished
      end
    end
  end

  #: -> Symbol
  def outcome = self.class.outcome_of(state)

  #: -> bool
  def successful? = outcome == :success

  #: -> bool
  def failed? = outcome == :failure

  #: -> bool
  def unfinished? = outcome == :unfinished

  #: -> bool
  def executed? = state == 'executed'

  #: -> bool
  def reversed? = state == 'reversed'

  #: -> bool
  def unconfirmed? = state == 'unconfirmed'

  #: -> bool
  def waiting_for_customer? = WAITING_FOR_CUSTOMER_STATES.include?(state)

  #: -> bool
  def refused? = state == 'refused'

  #: -> bool
  def direct_charge? = Integration.of(self).direct_charge?

  #: -> bool
  def card_not_saved? = storing? && successful? && card.nil?

  #: -> bool
  def settled? = !settled_at.nil?

  #: -> bool
  def reversable? = executed? && !settled?

  #: -> bool
  def refundable? = executed? && settled?

  private

  # @override
  #: -> String
  def public_id_prefix = 'pay'
end
