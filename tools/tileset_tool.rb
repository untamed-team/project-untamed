require 'fileutils'

module RPG
  class Tileset
    attr_accessor :id, :name, :tileset_name, :autotile_names
    attr_accessor :panorama_name, :panorama_hue
    attr_accessor :fog_name, :fog_hue, :fog_opacity, :fog_blend_type
    attr_accessor :fog_zoom, :fog_sx, :fog_sy
    attr_accessor :battleback_name
    attr_accessor :passages, :priorities, :terrain_tags

    def canonical_copy
      copy = self.class.new
      copy.id              = @id.to_i
      copy.name            = (@name || '').b
      copy.tileset_name    = (@tileset_name || '').b
      copy.autotile_names  = Array.new(7) { |i| ((@autotile_names && @autotile_names[i]) || '').b }
      copy.panorama_name   = (@panorama_name || '').b
      copy.panorama_hue    = @panorama_hue.to_i
      copy.fog_name        = (@fog_name || '').b
      copy.fog_hue         = @fog_hue.to_i
      copy.fog_opacity     = @fog_opacity.to_i
      copy.fog_blend_type  = @fog_blend_type.to_i
      copy.fog_zoom        = @fog_zoom.to_i
      copy.fog_sx          = @fog_sx.to_i
      copy.fog_sy          = @fog_sy.to_i
      copy.battleback_name = (@battleback_name || '').b
      copy.passages        = @passages
      copy.priorities      = @priorities
      copy.terrain_tags    = @terrain_tags
      copy
    end

    def to_deterministic_bytes
      c = canonical_copy
      strings = [
        c.name, c.tileset_name, *c.autotile_names,
        c.panorama_name, c.fog_name, c.battleback_name
      ]
      ints = [
        c.id, c.panorama_hue, c.fog_hue, c.fog_opacity,
        c.fog_blend_type, c.fog_zoom, c.fog_sx, c.fog_sy
      ]
      tables = [c.passages, c.priorities, c.terrain_tags]

      out = +'RMXP_TS1'
      out << ints.pack('l<*')
      strings.each do |s|
        out << [s.bytesize].pack('L<')
        out << s
      end
      tables.each do |t|
        raw = t._dump(0).b
        out << [raw.bytesize].pack('L<')
        out << raw
      end
      out
    end

    def self.from_deterministic_bytes(bytes)
      data = bytes.b
      raise 'Invalid tileset split file' unless data.byteslice(0, 8) == 'RMXP_TS1'
      pos = 8

      ints = data.byteslice(pos, 32).unpack('l<8')
      pos += 32

      strings = Array.new(12) do
        len = data.byteslice(pos, 4).unpack1('L<')
        pos += 4
        s = data.byteslice(pos, len)
        pos += len
        s
      end

      tables = Array.new(3) do
        len = data.byteslice(pos, 4).unpack1('L<')
        pos += 4
        raw = data.byteslice(pos, len)
        pos += len
        Table._load(raw)
      end

      t = new
      t.id, t.panorama_hue, t.fog_hue, t.fog_opacity,
        t.fog_blend_type, t.fog_zoom, t.fog_sx, t.fog_sy = ints
      t.name            = strings[0]
      t.tileset_name    = strings[1]
      t.autotile_names  = strings[2, 7]
      t.panorama_name   = strings[9]
      t.fog_name        = strings[10]
      t.battleback_name = strings[11]
      t.passages, t.priorities, t.terrain_tags = tables
      t
    end
  end
end

class Table
  def initialize(x, y = 1, z = 1)
    @dim = 1 + (y > 1 ? 1 : 0) + (z > 1 ? 1 : 0)
    @xsize, @ysize, @zsize = x, y, z
    @data = Array.new(x * y * z, 0)
  end

  def _dump(_limit)
    [@dim, @xsize, @ysize, @zsize, @xsize * @ysize * @zsize].pack('LLLLL') + @data.pack('S*')
  end

  def self._load(s)
    dim, x, y, z, size = s[0, 20].unpack('LLLLL')
    t = new(x, y, z)
    t.instance_variable_set(:@dim, dim)
    t.instance_variable_set(:@data, s[20, size * 2].unpack('S*'))
    t
  end
end

RXDATA_FILE = 'Data/Tilesets.rxdata'
SPLIT_DIR   = 'Data/Tilesets_Split'

def load_split_tileset(path)
  raw = File.binread(path)
  if raw.start_with?('RMXP_TS1')
    RPG::Tileset.from_deterministic_bytes(raw)
  else
    Marshal.load(raw).canonical_copy
  end
end

case ARGV[0]
when '--split'
  abort "Error: #{RXDATA_FILE} not found." unless File.exist?(RXDATA_FILE)

  FileUtils.mkdir_p(SPLIT_DIR)
  expected_files = []

  tilesets = File.open(RXDATA_FILE, 'rb') { |f| Marshal.load(f) }
  tilesets.each_with_index do |tileset, index|
    next if tileset.nil?

    safe_name = tileset.name.to_s.gsub(/[^0-9A-Za-z.\-]/, '_')
    filename  = format('%03d_%s.rxdata', index, safe_name)
    filepath  = File.join(SPLIT_DIR, filename)
    expected_files << filepath

    new_bytes = tileset.to_deterministic_bytes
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
  abort "Error: #{SPLIT_DIR} directory not found." unless Dir.exist?(SPLIT_DIR)

  tilesets = [nil]
  Dir.glob(File.join(SPLIT_DIR, '*.rxdata')).sort.each do |filepath|
    tileset = load_split_tileset(filepath)
    tilesets[tileset.id] = tileset
  end

  new_bytes = Marshal.dump(tilesets)
  if !File.exist?(RXDATA_FILE) || File.binread(RXDATA_FILE) != new_bytes
    File.binwrite(RXDATA_FILE, new_bytes)
    puts "Rebuilt #{RXDATA_FILE} with #{tilesets.compact.size} tilesets."
  else
    puts "#{RXDATA_FILE} is already up to date."
  end

when '--merge'
  base_path, ours_path, theirs_path = ARGV[1], ARGV[2], ARGV[3]
  abort 'Usage: ruby tools/tileset_tool.rb --merge BASE OURS THEIRS' unless base_path && ours_path && theirs_path

  conflicts = []
  pick = lambda do |label, b, o, t|
    if o == b
      t
    elsif t == b || o == t
      o
    else
      conflicts << "#{label}: base=#{b.inspect}, ours=#{o.inspect}, theirs=#{t.inspect}"
      o
    end
  end

  base   = load_split_tileset(base_path)
  ours   = load_split_tileset(ours_path)
  theirs = load_split_tileset(theirs_path)

  merged = RPG::Tileset.new
  %i[
    id name tileset_name panorama_name panorama_hue
    fog_name fog_hue fog_opacity fog_blend_type
    fog_zoom fog_sx fog_sy battleback_name
  ].each do |attr|
    merged.public_send(
      "#{attr}=",
      pick.call(attr, base.public_send(attr), ours.public_send(attr), theirs.public_send(attr))
    )
  end

  merged.autotile_names = Array.new(7) do |i|
    pick.call("autotile_names[#{i}]", base.autotile_names[i], ours.autotile_names[i], theirs.autotile_names[i])
  end

  %i[passages priorities terrain_tags].each do |tbl_attr|
    b_raw = base.public_send(tbl_attr)._dump(0)
    o_raw = ours.public_send(tbl_attr)._dump(0)
    t_raw = theirs.public_send(tbl_attr)._dump(0)

    b_vals = b_raw.byteslice(20, b_raw.bytesize - 20).unpack('S*')
    o_vals = o_raw.byteslice(20, o_raw.bytesize - 20).unpack('S*')
    t_vals = t_raw.byteslice(20, t_raw.bytesize - 20).unpack('S*')

    max_len = [b_vals.length, o_vals.length, t_vals.length].max
    m_vals = Array.new(max_len) do |i|
      pick.call("#{tbl_attr}[tile #{i}]", b_vals[i] || 0, o_vals[i] || 0, t_vals[i] || 0)
    end

    dim, x, y, z, _size = o_raw.byteslice(0, 20).unpack('LLLLL')
    header = [dim, [x, m_vals.length].max, y, z, m_vals.length].pack('LLLLL')
    merged.public_send("#{tbl_attr}=", Table._load(header + m_vals.pack('S*')))
  end

  File.binwrite(ours_path, merged.to_deterministic_bytes)
  unless conflicts.empty?
    warn "Tileset merge conflicts detected:\n  " + conflicts.join("\n  ")
    exit 1
  end
  exit 0

else
  abort 'Usage: ruby tools/tileset_tool.rb [--split | --combine | --merge BASE OURS THEIRS]'
end
