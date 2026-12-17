module Users
  class CategorySerializer
    include JSONAPI::Serializer
    attributes :name, :kind
  end
end
