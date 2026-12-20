# typed: strict
# frozen_string_literal: true

class Request < ApplicationRecord
  belongs_to :payment
  has_one :response

  enum :action, %i[create_charge start_iframe3 register_web_page check_charge find_charge discard_charge refund_charge reverse_charge find_refund]

  #: -> bool
  def readonly?
    persisted?
  end
end
