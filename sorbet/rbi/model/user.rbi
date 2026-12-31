# typed: strict

module Devise
  extend T::Sig

  module ClassMethods
    extend T::Sig

    sig do
      params(
        modules: Symbol,
        options: T::Hash[Symbol, T.untyped]
      ).void
    end
    def devise(*modules, **options); end
  end
end

class ActiveRecord::Base
  extend T::Sig
  extend Devise::ClassMethods
end

# The modules that `devise` includes in the model, which Tapioca has no compiler for.
class User
  include Devise::Models::Authenticatable
  include Devise::Models::DatabaseAuthenticatable
  include Devise::Models::Registerable
  include Devise::Models::Recoverable
  include Devise::Models::Rememberable
  include Devise::Models::Validatable
end
