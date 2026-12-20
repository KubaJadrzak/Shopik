# frozen_string_literal: true
# typed: strict

class Payment < ApplicationRecord
  SUCCESSFUL_STATES = %w[executed reversed refunded].freeze #: Array[String]
  # Espago leaves a charge in these states until the customer finishes paying, and ends it if they never do.
  WAITING_FOR_CUSTOMER_STATES = %w[new dcc_decision tds_redirected].freeze #: Array[String]
  FAILED_STATES = [*EspagoClient::Model::Charge::DECLINED_STATES, 'refused'].freeze #: Array[String]

  belongs_to :order, touch: true
  belongs_to :card, optional: true, touch: true
  has_many :requests
  has_many :responses

  before_create :generate_public_id

  delegate :user, to: :order

  # Any state Shopik doesn't know counts as unfinished, so that it never allows a second payment.
  scope :unfinished, -> { where.not(state: SUCCESSFUL_STATES + FAILED_STATES) }

  # Their charge can still change at Espago without Shopik doing anything.
  scope :should_be_checked, -> { unfinished.or(where(state: 'executed', settled_at: nil)) }

  enum :payment_method, %i[iframe secure_web_page iframe3 google_pay apple_pay saved_card]
  enum :cof, %i[storing]
  enum :kind, %i[sale]
  enum :espago_channel, %i[elavon_cc elavon_google_pay elavon_apple_pay]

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

  #: -> String
  def to_param
    public_id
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
  def refunded? = state == 'refunded'

  #: -> bool
  def unconfirmed? = state == 'unconfirmed'

  #: -> bool
  def waiting_for_customer? = WAITING_FOR_CUSTOMER_STATES.include?(state)

  #: -> bool
  def refused? = state == 'refused'

  #: -> bool
  def direct_charge? = PaymentMethod.of(self).direct_charge?

  #: -> bool
  def settled? = !settled_at.nil?

  #: -> bool
  def reversable? = executed? && !settled?

  #: -> bool
  def refundable? = executed? && settled?

  private

  #: -> void
  def generate_public_id
    self.public_id = "pay_#{SecureRandom.uuid}"
  end
end
