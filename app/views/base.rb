# typed: strict
# frozen_string_literal: true

# @abstract
class Views::Base < Components::Base
  #: -> ActiveSupport::Cache::Store
  def cache_store = Rails.cache

  #: { -> void } -> void
  def around_template(&)
    render(Components::Layout.new) { super }
  end

  # A view renders the whole document, so the development comments of `Components::Base` would land outside `<html>`.
  #: -> void
  def before_template = nil

  #: -> void
  def after_template = nil
end
