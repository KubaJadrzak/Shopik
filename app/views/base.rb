# typed: strict
# frozen_string_literal: true

# Abstract class for all page views. Every view is rendered inside `Components::Layout`.
#
# @abstract
class Views::Base < Components::Base
  # More caching options at https://www.phlex.fun/components/caching
  #: -> ActiveSupport::Cache::Store
  def cache_store = Rails.cache

  #: { -> void } -> void
  def around_template(&)
    render(Components::Layout.new) { super }
  end

  # A view renders the whole document, so the development-only
  # comments from `Components::Base` would land outside `<html>`.
  #: -> void
  def before_template = nil

  #: -> void
  def after_template = nil
end
