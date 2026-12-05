# frozen_string_literal: true

module Gallery
  # sRGB <-> OKLab/OKLCH conversions for the customizer's brand ramps.
  # Matrices follow Bjorn Ottosson's OKLab reference implementation.
  module ColorMath
    HEX_PATTERN = /\A#?(\h{3}|\h{6})\z/

    module_function

    # Returns "#rrggbb" (lowercase) for "#abc", "ABCDEF", "#aabbcc"; nil otherwise.
    def normalize_hex(value)
      match = HEX_PATTERN.match(value.to_s.strip) or return
      digits = match[1].downcase
      digits = digits.chars.map { |char| char * 2 }.join if digits.length == 3
      "##{digits}"
    end

    def hex_to_rgb(hex)
      digits = normalize_hex(hex) or raise ArgumentError, "Invalid hex color: #{hex.inspect}"
      [ digits[1, 2], digits[3, 2], digits[5, 2] ].map { |pair| pair.to_i(16) / 255.0 }
    end

    def rgb_to_hex(rgb)
      "#" + rgb.map { |channel| (channel.clamp(0, 1) * 255).round.to_s(16).rjust(2, "0") }.join
    end

    def to_linear(channel)
      channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055)**2.4
    end

    def to_gamma(channel)
      channel <= 0.0031308 ? channel * 12.92 : 1.055 * (channel**(1 / 2.4)) - 0.055
    end

    def rgb_to_oklab(rgb)
      r, g, b = rgb.map { |channel| to_linear(channel) }
      l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
      m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
      s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)

      [
        0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
      ]
    end

    def oklab_to_linear_rgb(lab)
      lightness, a, b = lab
      l = (lightness + 0.3963377774 * a + 0.2158037573 * b)**3
      m = (lightness - 0.1055613458 * a - 0.0638541728 * b)**3
      s = (lightness - 0.0894841775 * a - 1.2914855480 * b)**3

      [
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
      ]
    end

    def in_gamut?(linear_rgb, epsilon: 1e-6)
      linear_rgb.all? { |channel| channel >= -epsilon && channel <= 1 + epsilon }
    end

    # Maps into sRGB by reducing chroma at constant lightness and hue, then clips.
    def oklab_to_rgb(lab)
      linear = oklab_to_linear_rgb(lab)
      return linear.map { |channel| to_gamma(channel.clamp(0, 1)) } if in_gamut?(linear)

      lightness, a, b = lab
      chroma = Math.sqrt(a * a + b * b)
      hue = Math.atan2(b, a)
      low = 0.0
      high = chroma

      24.times do
        middle = (low + high) / 2
        candidate = [ lightness, middle * Math.cos(hue), middle * Math.sin(hue) ]
        in_gamut?(oklab_to_linear_rgb(candidate)) ? low = middle : high = middle
      end

      oklab_to_linear_rgb([ lightness, low * Math.cos(hue), low * Math.sin(hue) ])
        .map { |channel| to_gamma(channel.clamp(0, 1)) }
    end

    def oklab_to_oklch(lab)
      lightness, a, b = lab
      chroma = Math.sqrt(a * a + b * b)
      hue = (Math.atan2(b, a) * 180 / Math::PI) % 360

      [ lightness, chroma, hue ]
    end

    def oklch_to_oklab(lch)
      lightness, chroma, hue = lch
      radians = hue * Math::PI / 180

      [ lightness, chroma * Math.cos(radians), chroma * Math.sin(radians) ]
    end

    # Formats like the core palette: oklch(54.9% 0.244 262.8), hue "none" when achromatic.
    def format_oklch(lch)
      lightness, chroma, hue = lch
      chroma = chroma.round(3)
      hue = chroma.zero? ? "none" : trim(hue.round(1))

      "oklch(#{trim((lightness * 100).round(1))}% #{trim(chroma)} #{hue})"
    end

    def parse_oklch(string)
      match = string.to_s.match(/\Aoklch\(([\d.]+)% ([\d.]+) ([\d.]+|none)\)\z/) or
        raise ArgumentError, "Unsupported oklch value: #{string.inspect}"

      [ match[1].to_f / 100, match[2].to_f, match[3] == "none" ? 0.0 : match[3].to_f ]
    end

    # Hue delta in (-180, 180], circular.
    def hue_difference(to, from)
      ((to - from + 540) % 360) - 180
    end

    # WCAG 2 contrast ratio between two sRGB colors.
    def contrast_ratio(rgb, other)
      lighter, darker = [ relative_luminance(rgb), relative_luminance(other) ].sort.reverse

      (lighter + 0.05) / (darker + 0.05)
    end

    def relative_luminance(rgb)
      r, g, b = rgb.map { |channel| to_linear(channel) }

      0.2126 * r + 0.7152 * g + 0.0722 * b
    end

    def trim(number)
      number.to_s.sub(/\.0\z/, "")
    end
    private_class_method :trim
  end
end
