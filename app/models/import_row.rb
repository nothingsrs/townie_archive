# One row of an import. The title is how we point to it, such as "Sims, row 12".
ImportRow = Data.define(:key, :title, :values) do
  def [](field) = values[field]
  def blank? = values.values.none?
end
