# typed: strict
# frozen_string_literal: true

# The HTML document shared by all pages.
class Components::Layout < Components::Base
  include Phlex::Rails::Helpers::CSPMetaTag
  include Phlex::Rails::Helpers::CSRFMetaTags
  include Phlex::Rails::Helpers::Flash
  include Phlex::Rails::Helpers::JavaScriptIncludeTag
  include Phlex::Rails::Helpers::StyleSheetLinkTag
  include Phlex::Rails::Helpers::TurboRefreshMethodTag
  include Phlex::Rails::Helpers::TurboRefreshScrollTag

  #: { -> void } -> void
  def view_template(&)
    doctype
    html do
      head { head_content }
      body do
        div(class: 'container mt-2') { render Components::Navbar.new(user: current_user) }
        flash.each do |type, message|
          render Components::FlashController.new(type: type.to_s, message: message.to_s)
        end
        div(class: 'container mt-4', &)
      end
    end
  end

  # Nothing may come before the doctype.
  #: -> void
  def before_template = nil

  #: -> void
  def after_template = nil

  private

  #: -> void
  def head_content
    title { 'Shopik' }
    meta(name: 'viewport', content: 'width=device-width,initial-scale=1')
    meta(name: 'apple-mobile-web-app-capable', content: 'yes')
    meta(name: 'mobile-web-app-capable', content: 'yes')
    csrf_meta_tags
    csp_meta_tag
    link(rel: 'apple-touch-icon', href: '/icon.png')
    stylesheet_link_tag :app, 'data-turbo-track': 'reload'
    javascript_include_tag 'application', 'data-turbo-track': 'reload', type: 'module'
    stylesheet_link_tag 'application', 'data-turbo-track': 'reload'
    # Not `turbo_refreshes_with`: it only stores the tags with `provide :head`
    turbo_refresh_method_tag :morph
    turbo_refresh_scroll_tag :preserve
  end
end
