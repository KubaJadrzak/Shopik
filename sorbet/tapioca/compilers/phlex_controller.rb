# typed: ignore
# frozen_string_literal: true

require 'tapioca/dsl/compilers/phlex_controller'

# Not type checked: the patched compiler class comes from a gem file that has no RBI.
#
# phlex-stimulus 0.3.0 compiles every subclass of its controller component,
# including abstract ones like `Components::Controller`, which have no
# `controller_name` and make the compiler raise. Only compile the concrete ones.
module PhlexControllerSkipAbstract
  #: -> T::Enumerable[Module]
  def gather_constants
    super.select { |constant| T.unsafe(constant).controller_name }
  end
end

Tapioca::Compilers::PhlexController.singleton_class.prepend(PhlexControllerSkipAbstract)
