# frozen_string_literal: true
# typed: strict

# @abstract
class EspagoHistoryRecord < ApplicationRecord
  self.abstract_class = true

  belongs_to :payment

  #: -> bool
  def readonly?
    persisted?
  end
end
