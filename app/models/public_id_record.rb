# frozen_string_literal: true
# typed: strict

# @abstract
class PublicIdRecord < ApplicationRecord
  self.abstract_class = true

  before_create :generate_public_id

  #: -> String
  def to_param = self[:public_id]

  private

  # @abstract
  #: -> String
  def public_id_prefix = super

  #: -> void
  def generate_public_id
    self[:public_id] = "#{public_id_prefix}_#{SecureRandom.uuid}"
  end
end
