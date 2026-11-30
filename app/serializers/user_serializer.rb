class UserSerializer < Blueprinter::Base
  identifier :id
  fields :email, :created_at
end
