# Something to check before importing. Problems never stop an import: text says what happens if it's left alone.
# options are the choices that fix it. If they're nil, any text does. If they're empty, there's nothing to choose.
ImportProblem = Data.define(:key, :title, :text, :options, :rows) do
  def fixable? = options.nil? || options.any?
end
