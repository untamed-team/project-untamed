require 'fileutils'

module RPG
  class Tileset
    attr_accessor :id, :name, :tileset_name, :autotile_names
    attr_accessor :panorama_name, :panorama_hue
    attr_accessor :fog_name, :fog_hue, :fog_opacity, :fog_blend_type
    attr_accessor :fog_zoom, :fog_sx, :fog_sy
    attr_accessor :battleback_name
    attr_accessor :passages, :priorities, :terrain_tags

    def normalize_str(val)
      val.is_a?(String) ? val.b : val
    end

    def canonical_copy
      copy = self.class.new
      copy.id              = @id
      copy.name            = normalize_str(@name)
      copy.tileset_name    = normalize_str(@tileset_name)
      copy.autotile_names  = @autotile_names.is_a?(Array) ? @autotile_names.map { |s| normalize_str(s) } : @autotile_names
      copy.panorama_name   = normalize_str(@panorama_name)
      copy.panorama_hue    = @panorama_hue
      copy.fog_name        = normalize_str(@fog_name)
      copy.fog_hue         = @fog_hue
      copy.fog_opacity     = @fog_opacity
      copy.fog_blend_type  = @fog_blend_type
      copy.fog_zoom        = @fog_zoom
      copy.fog_sx          = @fog_sx
      copy.fog_sy          = @fog_sy
      copy.battleback_name = normalize_str(@battleback_name)
      copy.passages        = @passages
      copy.priorities      = @priorities
      copy.terrain_tags    = @terrain_tags
      copy
    end

  end
end


class Table
  def initialize(x, y = 1, z = 1)
    @dim = 1 + (y > 1 ? 1 : 0) + (z > 1 ? 1 : 0)
    @xsize, @ysize, @zsize = x, y, z
    @data = Array.new(x * y * z, 0)
  end

  def _dump(limit)
    [@dim, @xsize, @ysize, @zsize, @xsize * @ysize * @zsize].pack('LLLLL') + @data.pack('S*')
  end

  def self._load(s)
    dim, x, y, z, size = s[0, 20].unpack('LLLLL')
    t = new(x, y, z)
    t.instance_variable_set(:@data, s[20, size * 2].unpack('S*'))
    t
  end
end

RXDATA_FILE = 'Data/Tilesets.rxdata'
SPLIT_DIR   = 'Data/Tilesets_Split'

case ARGV[0]
when '--split'
  unless File.exist?(RXDATA_FILE)
    abort "Error: #{RXDATA_FILE} not found."
  end

  FileUtils.mkdir_p(SPLIT_DIR)
  expected_files = []

  tilesets = File.open(RXDATA_FILE, 'rb') { |f| Marshal.load(f) }
  tilesets.each_with_index do |tileset, index|
    next if tileset.nil?

    safe_name = tileset.name.gsub(/[^0-9A-Za-z.\-]/, '_')
    filename  = format('%03d_%s.rxdata', index, safe_name)
    filepath  = File.join(SPLIT_DIR, filename)
    expected_files << filepath

    new_bytes = Marshal.dump(tileset.canonical_copy)
    if !File.exist?(filepath) || File.binread(filepath) != new_bytes
      File.binwrite(filepath, new_bytes)
      puts "Updated #{filepath}"
    end
  end

  Dir.glob(File.join(SPLIT_DIR, '*.rxdata')).each do |existing|
    unless expected_files.include?(existing)
      File.delete(existing)
      puts "Removed #{existing}"
    end
  end

  puts "Split complete (#{tilesets.compact.size} tilesets)."

when '--combine'
  unless Dir.exist?(SPLIT_DIR)
    abort "Error: #{SPLIT_DIR} directory not found."
  end

  tilesets = [nil]
  Dir.glob(File.join(SPLIT_DIR, '*.rxdata')).sort.each do |filepath|
    tileset = File.open(filepath, 'rb') { |f| Marshal.load(f) }
    tilesets[tileset.id] = tileset.canonical_copy
  end

  new_bytes = Marshal.dump(tilesets)
  if !File.exist?(RXDATA_FILE) || File.binread(RXDATA_FILE) != new_bytes
    File.binwrite(RXDATA_FILE, new_bytes)
    puts "Rebuilt #{RXDATA_FILE} with #{tilesets.compact.size} tilesets."
  else
    puts "#{RXDATA_FILE} is already up to date."
  end

else
  puts 'Usage: ruby tools/tileset_tool.rb [--split | --combine]'
end
