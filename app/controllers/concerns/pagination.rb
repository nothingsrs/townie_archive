# Splits a list into pages, using ?page=2 in the address.
module Pagination
  PER_PAGE = 10

  private

  def paginate(records)
    @match_count = records.count
    @page_count = [ @match_count.fdiv(PER_PAGE).ceil, 1 ].max
    @page = params[:page].to_s.to_i.clamp(1, @page_count)

    records.limit(PER_PAGE).offset((@page - 1) * PER_PAGE)
  end
end
