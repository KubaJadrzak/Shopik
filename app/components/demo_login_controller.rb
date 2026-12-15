# typed: strict
# frozen_string_literal: true

module Components
  # Fills in the sign in form with a demo account and submits it.
  class DemoLoginController < Controller
    self.controller_name = 'demo-login'

    actions :login

    #: (email: String, password: String) -> void
    def initialize(email:, password:)
      @email = email
      @password = password
    end

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        class: 'mt-3 text-center',
        data:  {
          controller: self.class.controller_name,
          self.class.value_key(:email)    => @email,
          self.class.value_key(:password) => @password,
        },
      ) do
        button(type: 'button', class: 'btn btn-primary', data: self.class.login_on('click')) do
          'Sign in as Example User'
        end
      end
    end
  end
end
