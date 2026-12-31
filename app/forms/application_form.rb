# typed: strict
# frozen_string_literal: true

# @abstract
class ApplicationForm < Shale::Mapper
  include Shale::Builder
  include ActiveModel::Validations
  include Shale::Builder::NestedValidations
end
