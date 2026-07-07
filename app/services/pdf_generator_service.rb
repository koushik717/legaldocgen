require "prawn"

# Generates a styled PDF from a Document's rendered_content using Prawn.
# This keeps PDF concerns out of the job and model layers.
class PdfGeneratorService
  FONT_SIZE_TITLE   = 18
  FONT_SIZE_HEADING = 13
  FONT_SIZE_BODY    = 10
  MARGIN            = 50

  def initialize(document)
    @document = document
  end

  def render_to(path)
    Prawn::Document.generate(path.to_s, margin: MARGIN) do |pdf|
      render_header(pdf)
      render_body(pdf)
      render_footer(pdf)
    end
  end

  private

  def render_header(pdf)
    pdf.font_size(FONT_SIZE_TITLE) do
      pdf.text "LegalDocGen", align: :center, style: :bold, color: "1a1a2e"
    end
    pdf.move_down 4
    pdf.stroke_horizontal_rule
    pdf.move_down 12

    pdf.font_size(FONT_SIZE_HEADING) do
      pdf.text @document.title, align: :center, style: :bold
    end
    pdf.move_down 4

    pdf.font_size(8) do
      pdf.text "Generated: #{Time.current.strftime('%B %d, %Y at %H:%M UTC')} · Document ##{@document.id}",
               align: :center, color: "666666"
    end
    pdf.move_down 16
    pdf.stroke_horizontal_rule
    pdf.move_down 20
  end

  def render_body(pdf)
    paragraphs = @document.rendered_content.to_s.split(/\n{2,}/)
    paragraphs.each do |para|
      text = para.strip
      next if text.empty?

      if text =~ /\A(ARTICLE|SECTION|WHEREAS|NOW, THEREFORE|\d+\.)[\s\S]*/i
        pdf.font_size(FONT_SIZE_HEADING) do
          pdf.text text, style: :bold
        end
      else
        pdf.font_size(FONT_SIZE_BODY) do
          pdf.text text, align: :justify, leading: 4
        end
      end
      pdf.move_down 10
    end
  end

  def render_footer(pdf)
    pdf.repeat(:all) do
      pdf.bounding_box([pdf.bounds.left, pdf.bounds.bottom + 20],
                       width: pdf.bounds.width) do
        pdf.stroke_horizontal_rule
        pdf.move_down 4
        pdf.font_size(7) do
          pdf.text "CONFIDENTIAL — #{@document.company.name} — Page #{pdf.page_number}",
                   align: :center, color: "999999"
        end
      end
    end
  end
end
