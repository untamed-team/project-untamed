#===============================================================================
# Global Settings
#===============================================================================
module Settings
  DEMO_NUMBER = 2
  HOTFIX_NUMBER = 0
  DEMO_NUMBER_VARIABLE = 51
end

#######################Confirm Forget Move#######################
#===============================================================================
# Confirm Forget Move (Fear not a Misclick!)
#===============================================================================
class PokemonSummary_Scene
  def pbChooseMoveToForget(move_to_learn)
    new_move = (move_to_learn) ? Pokemon::Move.new(move_to_learn) : nil
    selmove = 0
    maxmove = (new_move) ? Pokemon::MAX_MOVES : Pokemon::MAX_MOVES - 1
    while !@confirmed
      loop do
        Graphics.update
        Input.update
        pbUpdate
        if Input.trigger?(Input::BACK)
          selmove = Pokemon::MAX_MOVES
          pbPlayCloseMenuSE if new_move
          #confirm the player wants to back out if BACK is pressed before a move
          #is selected
          @confirmed = true
          break
        elsif Input.trigger?(Input::USE)
          #pbPlayDecisionSE
          break
        elsif Input.trigger?(Input::UP)
          selmove -= 1
          selmove = maxmove if selmove < 0
          if selmove < Pokemon::MAX_MOVES && selmove >= @pokemon.numMoves
            selmove = @pokemon.numMoves - 1
          end
          @sprites["movesel"].index = selmove
          selected_move = (selmove == Pokemon::MAX_MOVES) ? new_move : @pokemon.moves[selmove]
          drawSelectedMove(new_move, selected_move)
        elsif Input.trigger?(Input::DOWN)
          selmove += 1
          selmove = 0 if selmove > maxmove
          if selmove < Pokemon::MAX_MOVES && selmove >= @pokemon.numMoves
            selmove = (new_move) ? maxmove : 0
          end
          @sprites["movesel"].index = selmove
          selected_move = (selmove == Pokemon::MAX_MOVES) ? new_move : @pokemon.moves[selmove]
          drawSelectedMove(new_move, selected_move)
        end
      end #of loop do
      if selmove < 4
        #a move was selected and the player did not back out
        oldMoveName = @pokemon.moves[selmove].name
        if pbConfirmMessage(_INTL("Forget {1} to learn {2}?", oldMoveName, new_move.name))
          @confirmed = true
        else
          #go back into the loop
          @confirmed = false
        end
      end
    end #of while !@confirmed
    return (selmove == Pokemon::MAX_MOVES) ? -1 : selmove
  end
end

#######################Sweet Scent Modifications#######################
#===============================================================================
# Sweet Scent
#===============================================================================
def pbSweetScent
  #if $game_screen.weather_type != :None
  #  pbMessage(_INTL("The sweet scent faded for some reason..."))
  #  return
  #end
 
  #play the se for sweet scent
  pbSEPlay("Anim/Sweet Scent")
 
  viewport = Viewport.new(0,0,Graphics.width,Graphics.height)
  viewport.z = 999999
  count = 0
  viewport.color.red   = 255
  viewport.color.green = 105
  viewport.color.blue  = 180
  #was alphaDiff = 12 * 20 / Graphics.frame_rate
  #changed from 12 to 4 to slow down the animation
  alphaDiff = 4 * 20 / Graphics.frame_rate
  loop do
    if count==0 && viewport.color.alpha<128
      viewport.color.alpha += alphaDiff
    elsif count>Graphics.frame_rate/4
      viewport.color.alpha -= alphaDiff
      break if viewport.color.alpha<=0
    else
      count += 1
    end
    Graphics.update
    Input.update
    pbUpdateSceneMap

  end
  viewport.dispose
  enctype = $PokemonEncounters.encounter_type
  if !enctype || !$PokemonEncounters.encounter_possible_here? ||
     !pbEncounter(enctype)
    pbMessage(_INTL("There appears to be nothing here..."))
  end
end

#######################Pokemon Storage Modifications#######################

#===============================================================================
# Pokémon storage visuals
#===============================================================================
class PokemonStorageScene
  attr_reader :quickswap

def pbSetArrow(arrow, selection)
    case selection
    when -1, -4, -5 # Box name, move left, move right
      #added by Gardenette
      if !Input.press?(Input::CTRL)
      arrow.x = 157 * 2
      arrow.y = -12 * 2
      end #added by Gardenette
    when -2 # Party Pokémon
      arrow.x = 119 * 2
      arrow.y = 139 * 2
    when -3 # Close Box
      arrow.x = 207 * 2
      arrow.y = 139 * 2
    else
      arrow.x = (97 + (24 * (selection % PokemonBox::BOX_WIDTH))) * 2
      arrow.y = (8 + (24 * (selection / PokemonBox::BOX_WIDTH))) * 2
    end
  end

  def pbChangeSelection(key, selection)
    case key
    when Input::UP
      case selection
      when -1   # Box name
        selection = -2
      when -2   # Party
        selection = PokemonBox::BOX_SIZE - 1 - (PokemonBox::BOX_WIDTH * 2 / 3)   # 25
      when -3   # Close Box
        selection = PokemonBox::BOX_SIZE - (PokemonBox::BOX_WIDTH / 3)   # 28
      else
        selection -= PokemonBox::BOX_WIDTH
        selection = -1 if selection < 0
      end
    when Input::DOWN
      case selection
      when -1   # Box name
        selection = PokemonBox::BOX_WIDTH / 3   # 2
      when -2   # Party
        selection = -1
      when -3   # Close Box
        selection = -1
      else
        selection += PokemonBox::BOX_WIDTH
        if selection >= PokemonBox::BOX_SIZE
          if selection < PokemonBox::BOX_SIZE + (PokemonBox::BOX_WIDTH / 2)
            selection = -2   # Party
          else
            selection = -3   # Close Box
          end
        end
      end
    when Input::LEFT
      #added by Gardenette
      if !Input.press?(Input::CTRL)

      if selection == -1   # Box name
        selection = -4   # Move to previous box
      elsif selection == -2
        selection = -3
      elsif selection == -3
        selection = -2
      elsif (selection % PokemonBox::BOX_WIDTH) == 0   # Wrap around
        selection += PokemonBox::BOX_WIDTH - 1
      else
        selection -= 1
      end
      
      end #added by Gardenette
    when Input::RIGHT
      #added by Gardenette
      if !Input.press?(Input::CTRL)

      if selection == -1   # Box name
        selection = -5   # Move to next box
      elsif selection == -2
        selection = -3
      elsif selection == -3
        selection = -2
      elsif (selection % PokemonBox::BOX_WIDTH) == PokemonBox::BOX_WIDTH - 1   # Wrap around
        selection -= PokemonBox::BOX_WIDTH - 1
      else
        selection += 1
      end
      end #added by Gardenette
    end
    return selection
  end

  def pbPartySetArrow(arrow, selection)
    return if selection < 0
    xvalues = []   # [200, 272, 200, 272, 200, 272, 236]
    yvalues = []   # [2, 18, 66, 82, 130, 146, 220]
    Settings::MAX_PARTY_SIZE.times do |i|
      xvalues.push(200 + (72 * (i % 2)))
      yvalues.push(2 + (16 * (i % 2)) + (64 * (i / 2)))
    end
    xvalues.push(236)
    yvalues.push(220)
    arrow.angle = 0
    arrow.mirror = false
    arrow.ox = 0
    arrow.oy = 0
    arrow.x = xvalues[selection]
    arrow.y = yvalues[selection]
  end

  def pbPartyChangeSelection(key, selection)
    case key
    when Input::LEFT
      selection -= 1
      selection = Settings::MAX_PARTY_SIZE if selection < 0
    when Input::RIGHT
      selection += 1
      selection = 0 if selection > Settings::MAX_PARTY_SIZE
    when Input::UP
      if selection == Settings::MAX_PARTY_SIZE
        selection = Settings::MAX_PARTY_SIZE - 1
      else
        selection -= 2
        selection = Settings::MAX_PARTY_SIZE if selection < 0
      end
    when Input::DOWN
      if selection == Settings::MAX_PARTY_SIZE
        selection = 0
      else
        selection += 2
        selection = Settings::MAX_PARTY_SIZE if selection > Settings::MAX_PARTY_SIZE
      end
    end
    return selection
  end

  def pbSelectBoxInternal(_party)
    selection = @selection
    pbSetArrow(@sprites["arrow"], selection)
    pbUpdateOverlay(selection)
    pbSetMosaic(selection)
    loop do
      Graphics.update
      Input.update
      key = -1
      key = Input::DOWN if Input.repeat?(Input::DOWN)
      key = Input::RIGHT if Input.repeat?(Input::RIGHT)
      key = Input::LEFT if Input.repeat?(Input::LEFT)
      key = Input::UP if Input.repeat?(Input::UP)
      if key >= 0
        pbPlayCursorSE
        selection = pbChangeSelection(key, selection)
        pbSetArrow(@sprites["arrow"], selection)
        case selection
        when -4
          nextbox = (@storage.currentBox + @storage.maxBoxes - 1) % @storage.maxBoxes
          pbSwitchBoxToLeft(nextbox)
          @storage.currentBox = nextbox
        when -5
          nextbox = (@storage.currentBox + 1) % @storage.maxBoxes
          pbSwitchBoxToRight(nextbox)
          @storage.currentBox = nextbox
        end
        selection = -1 if [-4, -5].include?(selection)
        pbUpdateOverlay(selection)
        pbSetMosaic(selection)
      end
      self.update
      #edited by Gardenette to be friendly towards WASD players
      #if Input.trigger?(Input::JUMPUP)
      if Input.press?(Input::CTRL) && Input.trigger?(Input::LEFT)
        pbPlayCursorSE
        nextbox = (@storage.currentBox + @storage.maxBoxes - 1) % @storage.maxBoxes
        pbSwitchBoxToLeft(nextbox)
        @storage.currentBox = nextbox
        pbUpdateOverlay(selection)
        pbSetMosaic(selection)
      #edited by Gardenette to be friendly towards WASD players
      #elsif Input.trigger?(Input::JUMPDOWN)
      elsif Input.press?(Input::CTRL) && Input.trigger?(Input::RIGHT)
        pbPlayCursorSE
        nextbox = (@storage.currentBox + 1) % @storage.maxBoxes
        pbSwitchBoxToRight(nextbox)
        @storage.currentBox = nextbox
        pbUpdateOverlay(selection)
        pbSetMosaic(selection)
      elsif Input.trigger?(Input::SPECIAL)   # Jump to box name
        if selection != -1
          pbPlayCursorSE
          selection = -1
          pbSetArrow(@sprites["arrow"], selection)
          pbUpdateOverlay(selection)
          pbSetMosaic(selection)
        end
      elsif Input.trigger?(Input::ACTION) && @command == 0   # Organize only
        pbPlayDecisionSE
        pbSetQuickSwap(!@quickswap)
      elsif Input.trigger?(Input::BACK)
        @selection = selection
        return nil
      elsif Input.trigger?(Input::USE)
        @selection = selection
        if selection >= 0
          return [@storage.currentBox, selection]
        elsif selection == -1   # Box name
          return [-4, -1]
        elsif selection == -2   # Party Pokémon
          return [-2, -1]
        elsif selection == -3   # Close Box
          return [-3, -1]
        end
      end
    end
  end
end #of class


##############################################
#===============================================================================
# Wild Pokemon Knock away Pokeballs
#===============================================================================
module Battle::CatchAndStoreMixin
def pbThrowPokeBall(idxBattler, ball, catch_rate = nil, showPlayer = false)
    # Determine which Pokémon you're throwing the Poké Ball at
    battler = nil
    if opposes?(idxBattler)
      battler = @battlers[idxBattler]
    else
      battler = @battlers[idxBattler].pbDirectOpposing(true)
    end
    battler = battler.allAllies[0] if battler.fainted?
    # Messages
    itemName = GameData::Item.get(ball).name
    if battler.fainted?
      if itemName.starts_with_vowel?
        pbDisplay(_INTL("{1} threw an {2}!", pbPlayer.name, itemName))
      else
        pbDisplay(_INTL("{1} threw a {2}!", pbPlayer.name, itemName))
      end
      pbDisplay(_INTL("But there was no target..."))
      return
    end
    if itemName.starts_with_vowel?
      pbDisplayBrief(_INTL("{1} threw an {2}!", pbPlayer.name, itemName))
    else
      pbDisplayBrief(_INTL("{1} threw a {2}!", pbPlayer.name, itemName))
    end
    
    #Pokemon knocked away Pokeball
    if $game_switches[66]
      @scene.pbThrowAndDeflect(ball, 1)
      pbDisplay(_INTL("The Poké Ball was knocked away!"))
      return
    end
    
    # Animation of opposing trainer blocking Poké Balls (unless it's a Snag Ball
    # at a Shadow Pokémon)
    if trainerBattle? && !(GameData::Item.get(ball).is_snag_ball? && battler.shadowPokemon?)
      @scene.pbThrowAndDeflect(ball, 1)
      pbDisplay(_INTL("The Trainer blocked your Poké Ball! Don't be a thief!"))
      return
    end
    # Calculate the number of shakes (4=capture)
    pkmn = battler.pokemon
    @criticalCapture = false
    numShakes = pbCaptureCalc(pkmn, battler, catch_rate, ball)
    PBDebug.log("[Threw Poké Ball] #{itemName}, #{numShakes} shakes (4=capture)")
    # Animation of Ball throw, absorb, shake and capture/burst out
    @scene.pbThrow(ball, numShakes, @criticalCapture, battler.index, showPlayer)
    # Outcome message
    case numShakes
    when 0
      pbDisplay(_INTL("Oh no! The Pokémon broke free!"))
      Battle::PokeBallEffects.onFailCatch(ball, self, battler)
    when 1
      pbDisplay(_INTL("Aww! It appeared to be caught!"))
      Battle::PokeBallEffects.onFailCatch(ball, self, battler)
    when 2
      pbDisplay(_INTL("Aargh! Almost had it!"))
      Battle::PokeBallEffects.onFailCatch(ball, self, battler)
    when 3
      pbDisplay(_INTL("Gah! It was so close, too!"))
      Battle::PokeBallEffects.onFailCatch(ball, self, battler)
    when 4
      pbDisplayBrief(_INTL("Gotcha! {1} was caught!", pkmn.name))
      @scene.pbThrowSuccess   # Play capture success jingle
      pbRemoveFromParty(battler.index, battler.pokemonIndex)
      # Gain Exp
      if Settings::GAIN_EXP_FOR_CAPTURE
        battler.captured = true
        pbGainExp
        battler.captured = false
      end
      battler.pbReset
      if pbAllFainted?(battler.index)
        @decision = (trainerBattle?) ? 1 : 4   # Battle ended by win/capture
      end
			if @decision == 4 # battle ended by catching a wild mon
				increaseChain(pkmn.species)
      end
      # Modify the Pokémon's properties because of the capture
      if GameData::Item.get(ball).is_snag_ball?
        pkmn.owner = Pokemon::Owner.new_from_trainer(pbPlayer)
      end
      Battle::PokeBallEffects.onCatch(ball, self, pkmn)
      pkmn.poke_ball = ball
      pkmn.makeUnmega if pkmn.mega?
      pkmn.makeUnprimal
      pkmn.update_shadow_moves if pkmn.shadowPokemon?
      pkmn.record_first_moves
      # Reset form
      pkmn.forced_form = nil if MultipleForms.hasFunction?(pkmn.species, "getForm")
      @peer.pbOnLeavingBattle(self, pkmn, true, true)
      # Make the Poké Ball and data box disappear
      @scene.pbHideCaptureBall(idxBattler)
      # Save the Pokémon for storage at the end of battle
      @caughtPokemon.push(pkmn)
    end
    if numShakes != 4
      @first_poke_ball = ball if !@poke_ball_failed
      @poke_ball_failed = true
    end
  end #pbThrowPokeBall
end #module Battle::CatchAndStoreMixin

#===============================================================================
# JUMPUP/JUPDOWN Changed to Control+Up or Control+Down
#===============================================================================
class SpriteWindow_Selectable < SpriteWindow_Base
def update
    super
    if self.active && @item_max > 0 && @index >= 0 && !@ignore_input
      if Input.repeat?(Input::UP) && !Input.press?(Input::CTRL)
        if @index >= @column_max ||
           (Input.trigger?(Input::UP) && (@item_max % @column_max) == 0)
          oldindex = @index
          @index = (@index - @column_max + @item_max) % @item_max
          if @index != oldindex
            pbPlayCursorSE
            update_cursor_rect
          end
        end
      elsif Input.repeat?(Input::DOWN) && !Input.press?(Input::CTRL)
        if @index < @item_max - @column_max ||
           (Input.trigger?(Input::DOWN) && (@item_max % @column_max) == 0)
          oldindex = @index
          @index = (@index + @column_max) % @item_max
          if @index != oldindex
            pbPlayCursorSE
            update_cursor_rect
          end
        end
      elsif Input.repeat?(Input::LEFT)
        if @column_max >= 2 && @index > 0
          oldindex = @index
          @index -= 1
          if @index != oldindex
            pbPlayCursorSE
            update_cursor_rect
          end
        end
      elsif Input.repeat?(Input::RIGHT)
        if @column_max >= 2 && @index < @item_max - 1
          oldindex = @index
          @index += 1
          if @index != oldindex
            pbPlayCursorSE
            update_cursor_rect
          end
        end
      elsif Input.repeat?(Input::UP) && Input.press?(Input::CTRL)
        if @index > 0
          oldindex = @index
          @index = [self.index - self.page_item_max, 0].max
          if @index != oldindex
            pbPlayCursorSE
            self.top_row -= self.page_row_max
            update_cursor_rect
          end
        end
      elsif Input.repeat?(Input::DOWN) && Input.press?(Input::CTRL)
        if @index < @item_max - 1
          oldindex = @index
          @index = [self.index + self.page_item_max, @item_max - 1].min
          if @index != oldindex
            pbPlayCursorSE
            self.top_row += self.page_row_max
            update_cursor_rect
          end
        end
      end
    end
  end #end of update
end #end of class

#===============================================================================
# Change Player Battle Back Depending on whether Pokemon Followers are on
#===============================================================================
module GameData
  class TrainerType
    def self.player_back_sprite_filename(tr_type)
      outfit = ($player) ? $player.outfit : 0
      
      #return self.check_file(tr_type, "Graphics/Trainers/", sprintf("_%d", outfit), "_back")
      
      #if Pokemon Followers EX - slide into battle - is on, use the
      #pointing backsprite for the player. Otherwise, use the regular
      if FollowingPkmn::SLIDE_INTO_BATTLE && !FollowingPkmn::FAINTED_FOLLOWERS
        #slide into battle and use the first pokemon since the first pokemon
        #can't be fainted, so point
        return self.check_file(tr_type, "Graphics/Trainers/", sprintf("_%d", outfit), "_back_point")
      elsif FollowingPkmn::SLIDE_INTO_BATTLE && !$Trainer.pokemon_party[0].fainted?
        #slide into battle is on, fainted followers are allowed, and the first
        #pokemon in the party is not fainted, so point
        return self.check_file(tr_type, "Graphics/Trainers/", sprintf("_%d", outfit), "_back_point")
      else
        #use the regular back sprite
        return self.check_file(tr_type, "Graphics/Trainers/", sprintf("_%d", outfit), "_back")
      end
      
      
    end
  end #of class
end #of module

#===============================================================================
# Trainer Card UI Tweaks
#===============================================================================
class PokemonTrainerCard_Scene
def pbDrawTrainerCardFront
    overlay = @sprites["overlay"].bitmap
    overlay.clear
    #baseColor   = Color.new(72, 72, 72)
    #shadowColor = Color.new(160, 160, 160)
    baseColor   = Color.new(255, 255, 255)
    shadowColor = Color.new(0, 0, 0)
    totalsec = $stats.play_time.to_i
    hour = totalsec / 60 / 60
    min = totalsec / 60 % 60
    time = (hour > 0) ? _INTL("{1}h {2}m", hour, min) : _INTL("{1}m", min)
    $PokemonGlobal.startTime = pbGetTimeNow if !$PokemonGlobal.startTime
    starttime = _INTL("{1} {2}, {3}",
                      pbGetAbbrevMonthName($PokemonGlobal.startTime.mon),
                      $PokemonGlobal.startTime.day,
                      $PokemonGlobal.startTime.year)
    textPositions = [
      [_INTL("Name"), 34, 70, 0, baseColor, shadowColor],
      [$player.name, 302, 70, 1, baseColor, shadowColor],
      [_INTL("ID No."), 332, 70, 0, baseColor, shadowColor],
      [sprintf("%05d", $player.public_ID), 468, 70, 1, baseColor, shadowColor],
      [_INTL("Money"), 34, 118, 0, baseColor, shadowColor],
      [_INTL("${1}", $player.money.to_s_formatted), 302, 118, 1, baseColor, shadowColor],
      [_INTL("Pokédex"), 34, 166, 0, baseColor, shadowColor],
      [sprintf("%d/%d", $player.pokedex.owned_count, $player.pokedex.seen_count), 302, 166, 1, baseColor, shadowColor],
      [_INTL("Time"), 34, 214, 0, baseColor, shadowColor],
      [time, 302, 214, 1, baseColor, shadowColor],
      [_INTL("Started"), 34, 262, 0, baseColor, shadowColor],
      [starttime, 302, 262, 1, baseColor, shadowColor]
    ]
    pbDrawTextPositions(overlay, textPositions)
    x = 72
    region = pbGetCurrentRegion(0) # Get the current region
    imagePositions = []
    8.times do |i|
      if $player.badges[i + (region * 8)]
        imagePositions.push(["Graphics/Pictures/Trainer Card/icon_badges", x, 310, i * 32, region * 32, 32, 32])
      end
      x += 48
    end
    pbDrawImagePositions(overlay, imagePositions)
  end
end

#===============================================================================
# (actually) Max out AI for all Trainer Types
#===============================================================================
module PBTrainerAI
  # Minimum skill level to be in each AI category.
  def self.minimumSkill; return 0;   end
  def self.mediumSkill;  return 0;  end
  def self.highSkill;    return 0;  end
  def self.bestSkill;    return 0; end
end
  
  
  
#===============================================================================
# Always get a Bite when Fishing
#===============================================================================
def pbFishing(hasEncounter, rodType = 1)
  $stats.fishing_count += 1
  speedup = ($player.first_pokemon && [:STICKYHOLD, :SUCTIONCUPS].include?($player.first_pokemon.ability_id))
  #biteChance = 20 + (25 * rodType)   # 45, 70, 95
  biteChance = 9999
  biteChance *= 1.5 if speedup   # 67.5, 100, 100
  hookChance = 100
  pbFishingBegin
  msgWindow = pbCreateMessageWindow
  ret = false
  loop do
    time = rand(5..10)
    time = [time, rand(5..10)].min if speedup
    message = ""
    time.times { message += ".   " }
    if pbWaitMessage(msgWindow, time)
      pbFishingEnd {
        pbMessageDisplay(msgWindow, _INTL("Reeled it in too fast..."))
      }
      break
    end
    if hasEncounter #&& rand(100) < biteChance
      $scene.spriteset.addUserAnimation(Settings::EXCLAMATION_ANIMATION_ID, $game_player.x, $game_player.y, true, 3)
      frames = Graphics.frame_rate - rand(Graphics.frame_rate / 2)   # 0.5-1 second
      if !pbWaitForInput(msgWindow, message + _INTL("\r\nOh! A bite!"), frames)
        pbFishingEnd {
          pbMessageDisplay(msgWindow, _INTL("The Pokémon got away..."))
        }
        break
      end
      #if Settings::FISHING_AUTO_HOOK || rand(100) < hookChance
        pbFishingEnd {
          pbMessageDisplay(msgWindow, _INTL("Landed a Pokémon!")) if !Settings::FISHING_AUTO_HOOK
        }
        ret = true
        break
      #end
#      biteChance += 15
#      hookChance += 15
    else
      pbFishingEnd {
        pbMessageDisplay(msgWindow, _INTL("There seems to be nothing here..."))
      }
      break
    end
  end
  pbDisposeMessageWindow(msgWindow)
  return ret
end

#===============================================================================
# Rick the Voltorb Troll
#===============================================================================
def pbTroll
  system("start https://www.youtube.com/watch?v=dQw4w9WgXcQ")
end

#===============================================================================
# Differentiate between pumpkaboo sizes and "wild pkmn" (trainer class) edits
#===============================================================================
def isWildBoss?(opp) #by low
  if opp.is_a?(Array)
    return opp.any? { |opponent| opponent.trainer_type == :WILD_PKMN }
  else
    return opp.trainer_type == :WILD_PKMN
  end
end

class Battle
def pbStartBattleSendOut(sendOuts)
    # "Want to battle" messages
    if wildBattle?
      foeParty = pbParty(1)
      case foeParty.length
      when 1
        pbDisplayPaused(_INTL("Oh! A wild {1} appeared!", foeParty[0].name))
        #added by Gardenette to help differentiate between pumpkaboo sizes in the wild
        #give messages depending on form (size)
        if foeParty[0].isSpecies?(:PUMPKABOO) || foeParty[0].isSpecies?(:GOURGEIST) 
          countrybumpkin = {
            0 => "It looks pretty small!", #small
            1 => "It looks to be average size!", #average
            2 => "It looks pretty large!", #large
            3 => "Woah! It's so big!" #super size
          }
          bumpkinmsg = countrybumpkin[foeParty[0].form]
          pbDisplayPaused(_INTL(bumpkinmsg))
          pbDisplayPaused(_INTL("thats what she said")) if foeParty[0].form == 3 && rand(10) == 0
        end
      when 2
        pbDisplayPaused(_INTL("Oh! A wild {1} and {2} appeared!", foeParty[0].name,
                              foeParty[1].name))
      when 3
        pbDisplayPaused(_INTL("Oh! A wild {1}, {2} and {3} appeared!", foeParty[0].name,
                              foeParty[1].name, foeParty[2].name))
      end
    else   # Trainer battle
      if isWildBoss?(@opponent)
        pbDisplayPaused(_INTL("...Something is approaching!"))
      else
        case @opponent.length
        when 1
          pbDisplayPaused(_INTL("You are challenged by {1}!", @opponent[0].full_name))
        when 2
          pbDisplayPaused(_INTL("You are challenged by {1} and {2}!", @opponent[0].full_name,
                                @opponent[1].full_name))
        when 3
          pbDisplayPaused(_INTL("You are challenged by {1}, {2} and {3}!",
                                @opponent[0].full_name, @opponent[1].full_name, @opponent[2].full_name))
        end
      end
    end
    # Send out Pokémon (opposing trainers first)
    [1, 0].each do |side|
      next if side == 1 && wildBattle?
      msg = ""
      toSendOut = []
      trainers = (side == 0) ? @player : @opponent
      # Opposing trainers and partner trainers's messages about sending out Pokémon
      trainers.each_with_index do |t, i|
        next if side == 0 && i == 0   # The player's message is shown last
        msg += "\r\n" if msg.length > 0
        sent = sendOuts[side][i]
        if isWildBoss?(t)
          case sent.length
          when 1
            msg += _INTL("A {1} is on a rampage!", @battlers[sent[0]].name)
          when 2
            msg += _INTL("Both {1} and {2} are on a rampage!",
                        @battlers[sent[0]].name, @battlers[sent[1]].name)
          when 3
            msg += _INTL("{1}, {2} and {3} are all on a rampage!",
                        @battlers[sent[0]].name, @battlers[sent[1]].name, @battlers[sent[2]].name)
          end
        else
          case sent.length
          when 1
            msg += _INTL("{1} sent out {2}!", t.full_name, @battlers[sent[0]].name)
          when 2
            msg += _INTL("{1} sent out {2} and {3}!", t.full_name,
                        @battlers[sent[0]].name, @battlers[sent[1]].name)
          when 3
            msg += _INTL("{1} sent out {2}, {3} and {4}!", t.full_name,
                        @battlers[sent[0]].name, @battlers[sent[1]].name, @battlers[sent[2]].name)
          end
        end
        toSendOut.concat(sent)
      end
      # The player's message about sending out Pokémon
      if side == 0
        msg += "\r\n" if msg.length > 0
        sent = sendOuts[side][0]
        case sent.length
        when 1
          msg += _INTL("Go! {1}!", @battlers[sent[0]].name)
        when 2
          msg += _INTL("Go! {1} and {2}!", @battlers[sent[0]].name, @battlers[sent[1]].name)
        when 3
          msg += _INTL("Go! {1}, {2} and {3}!", @battlers[sent[0]].name,
                       @battlers[sent[1]].name, @battlers[sent[2]].name)
        end
        toSendOut.concat(sent)
      end
      pbDisplayBrief(msg) if msg.length > 0
      # The actual sending out of Pokémon
      animSendOuts = []
      toSendOut.each do |idxBattler|
        animSendOuts.push([idxBattler, @battlers[idxBattler].pokemon])
      end
      pbSendOut(animSendOuts, true)
    end
  end
end

#===============================================================================
# Weather tweaks
#===============================================================================
#this doesn't work when put in this script. It does not overwrite what is in
#Overworld
#I am putting this here as a reminder that it is set up in the script called
#Overworld
# Set up various data related to the new map
EventHandlers.add(:on_enter_map, :setup_new_map,
  proc { |old_map_id|   # previous map ID, is 0 if no map ID
    # Record new Teleport destination
    new_map_metadata = $game_map.metadata
    if new_map_metadata&.teleport_destination
      $PokemonGlobal.healingSpot = new_map_metadata.teleport_destination
    end
    # End effects that apply only while on the map they were used
    $PokemonMap&.clear
    # Setup new wild encounter tables
    $PokemonEncounters&.setup($game_map.map_id)
    # Record the new map as having been visited
    $PokemonGlobal.visitedMaps[$game_map.map_id] = true
    # Set weather if new map has weather
    next if old_map_id == 0 || old_map_id == $game_map.map_id
    next if !new_map_metadata || !new_map_metadata.weather

    #added by Gardenette with advice from Maruno
    #dismiss weather change if map ID is San Cerigold and game switch for
    #defeated gym 1 is on
    next if $game_map.map_id == 4 && $game_switches[4]
    
    #dismiss weather change if map ID is San Cerigold Cemetery and game switch
    #for defeated gym 1 is on
    next if $game_map.map_id == 5 && $game_switches[4]
    
    map_infos = pbLoadMapInfos
    if $game_map.name == map_infos[old_map_id].name
      old_map_metadata = GameData::MapMetadata.try_get(old_map_id)
      next if old_map_metadata&.weather
    end
    new_weather = new_map_metadata.weather
    $game_screen.weather(new_weather[0], 9, 0) if rand(100) < new_weather[1]
  }
)

#===============================================================================
# Custom Encounter Types
#===============================================================================
class PokemonEncounters
  attr_reader :step_count

 # Returns the encounter method that the current encounter should be generated
  # from, depending on the player's current location.
  def encounter_type
    time = pbGetTimeNow
    ret = nil
    if $PokemonGlobal.surfing
      ret = find_valid_encounter_type_for_time(:Water, time)
     else   # Land/Cave (can have both in the same map)
      if has_land_encounters? && $game_map.terrain_tag($game_player.x, $game_player.y).land_wild_encounters
        ret = :BugContest if pbInBugContest? && has_encounter_type?(:BugContest)
        #added by Gardenette for EnCORNters
        if !ret && $game_map.terrain_tag($game_player.x, $game_player.y).id_number == 18
          ret = find_valid_encounter_type_for_time(:Corn, time)
        end
        
      
        ret = find_valid_encounter_type_for_time(:Land, time) if !ret
      end
      
      if !ret && has_cave_encounters?
        ret = find_valid_encounter_type_for_time(:Cave, time)
      end
    end
    return ret
  end
end #of class

#added by stygma
GameData::TerrainTag.register({
  :id                     => :Corn,
  :id_number              => 18,
  :shows_grass_rustle     => true,
  :land_wild_encounters   => true,
  :battle_environment     => :TallGrass
})

GameData::TerrainTag.register({
  :id                     => :DeepSand,
  :id_number              => 32,
  :shows_grass_rustle     => false,
  :land_wild_encounters   => true,
  :battle_environment     => :Sand
})

#See 'GameData::TerrainTag.register({' in 'class TerrainTag' for all terrain tags

#===============================================================================
# Play Pokemon Cry from Forms Page in Pokedex
#===============================================================================
#THIS CODE WAS PUT IN THE POKEDEX SECTION OF ARCKY'S REGION MAP FOR COMPATIBILITY
class PokemonPokedexInfo_Scene
  
  def drawPageForms
    @sprites["background"].setBitmap(_INTL("Graphics/Pictures/Pokedex/bg_forms"))
    overlay = @sprites["overlay"].bitmap
    base   = Color.new(88, 88, 80)
    shadow = Color.new(168, 184, 184)
    # Write species and form name
    formname = ""
    @available.each do |i|
      if i[1] == @gender && i[2] == @form
        formname = i[0]
        break
      end
    end
    textpos = [
      [GameData::Species.get(@species).name, Graphics.width / 2, Graphics.height - 82, 2, base, shadow],
      [formname, Graphics.width / 2, Graphics.height - 50, 2, base, shadow]
    ]
    
    # Draw text for playing Pokemon cry
    textpos.push([
        #_INTL("{1}/{2}",@subPage,@totalSubPages),
        #edited by Gardenette
        _INTL("{1}: Cry",$PokemonSystem.game_controls.find{|c| c.control_action=="Registered Item"}.key_name),
        Graphics.width-52,Graphics.height-82,1,BASE_COLOR,SHADOW_COLOR
      ])
    
    # Draw all text
    pbDrawTextPositions(overlay, textpos)
    
  end
  
  def pbScene
    Pokemon.play_cry(@species, @form)
    loop do
      Graphics.update
      Input.update
      pbUpdate
      dorefresh = false
      if Input.trigger?(Input::ACTION)
        pbSEStop
        Pokemon.play_cry(@species, @form) if @page == 1
      elsif Input.trigger?(Input::BACK)
        pbPlayCloseMenuSE
        break
      elsif Input.trigger?(Input::USE)
        case @page
        when 1   # Info
          @show_battled_count = !@show_battled_count
          dorefresh = true
        when 2   # Area
#          dorefresh = true
        when 3   # Forms
          if @available.length > 1
            pbPlayDecisionSE
            pbChooseForm
            dorefresh = true
          end
        end
        #added by Gardenette for playing the cry on Forms page
      elsif Input.trigger?(Input::SPECIAL)
        case @page
        when 1   # Info
        when 2   # Area
        when 3   # Forms
          Pokemon.play_cry(@species, @form)
        end
      elsif Input.trigger?(Input::UP)
        #hide evo method again
        @revealEvo = false
        
        oldindex = @index
        pbGoToPrevious
        if @index != oldindex
          pbUpdateDummyPokemon
          @available = pbGetAvailableForms
          pbSEStop
          (@page == 1) ? Pokemon.play_cry(@species, @form) : pbPlayCursorSE
          dorefresh = true
        end
      elsif Input.trigger?(Input::DOWN)
        #hide evo method again
        @revealEvo = false
        
        oldindex = @index
        pbGoToNext
        if @index != oldindex
          pbUpdateDummyPokemon
          @available = pbGetAvailableForms
          pbSEStop
          (@page == 1) ? Pokemon.play_cry(@species, @form) : pbPlayCursorSE
          dorefresh = true
        end
      elsif Input.trigger?(Input::LEFT)
        oldpage = @page
        @page -= 1
        @page = 1 if @page < 1
        #edited for FL's advanced pokedex page
        @page=@maxPage if @page>@maxPage
        if @page != oldpage
          pbPlayCursorSE
          dorefresh = true
        end
      elsif Input.trigger?(Input::RIGHT)
        oldpage = @page
        @page += 1
        @page = 1 if @page < 1
        @page=@maxPage if @page>@maxPage
        if @page != oldpage
          pbPlayCursorSE
          dorefresh = true
        end
      end
      if dorefresh
        drawPage(@page)
      end
    end
    return @index
  end
  
  
end #of class

#===============================================================================
# pbMoveRoute, but it repeats
#===============================================================================
def pbMoveRouteRepeat(event, commands, waitComplete = false)
  route = RPG::MoveRoute.new
  route.repeat    = true
  route.skippable = true
  route.list.clear
  route.list.push(RPG::MoveCommand.new(PBMoveRoute::ThroughOn))
  i = 0
  while i < commands.length
    case commands[i]
    when PBMoveRoute::Wait, PBMoveRoute::SwitchOn, PBMoveRoute::SwitchOff,
       PBMoveRoute::ChangeSpeed, PBMoveRoute::ChangeFreq, PBMoveRoute::Opacity,
       PBMoveRoute::Blending, PBMoveRoute::PlaySE, PBMoveRoute::Script
      route.list.push(RPG::MoveCommand.new(commands[i], [commands[i + 1]]))
      i += 1
    when PBMoveRoute::ScriptAsync
      route.list.push(RPG::MoveCommand.new(PBMoveRoute::Script, [commands[i + 1]]))
      route.list.push(RPG::MoveCommand.new(PBMoveRoute::Wait, [0]))
      i += 1
    when PBMoveRoute::Jump
      route.list.push(RPG::MoveCommand.new(commands[i], [commands[i + 1], commands[i + 2]]))
      i += 2
    when PBMoveRoute::Graphic
      route.list.push(RPG::MoveCommand.new(commands[i],
                                           [commands[i + 1], commands[i + 2],
                                            commands[i + 3], commands[i + 4]]))
      i += 4
    else
      route.list.push(RPG::MoveCommand.new(commands[i]))
    end
    i += 1
  end
  route.list.push(RPG::MoveCommand.new(PBMoveRoute::ThroughOff))
  route.list.push(RPG::MoveCommand.new(0))
  event&.force_move_route(route)
  return route
end

#===============================================================================
# Add Foreign Pokemon to Boxes if Party is Full
#===============================================================================
def pbAddForeignPokemon(pkmn, level = 1, owner_name = nil, nickname = nil, owner_gender = 0, see_form = true)
  #return false if !pkmn || $player.party_full?
  return false if !pkmn
  pkmn = Pokemon.new(pkmn, level) if !pkmn.is_a?(Pokemon)
  pkmn.owner = Pokemon::Owner.new_foreign(owner_name || "", owner_gender)
  pkmn.name = nickname[0, Pokemon::MAX_NAME_SIZE] if !nil_or_empty?(nickname)
  pkmn.calc_stats
  if owner_name
    pbMessage(_INTL("\\me[Pkmn get]{1} received a Pokémon from {2}.\1", $player.name, owner_name))
  else
    pbMessage(_INTL("\\me[Pkmn get]{1} received a Pokémon.\1", $player.name))
  end
  was_owned = $player.owned?(pkmn.species)
  $player.pokedex.set_seen(pkmn.species)
  $player.pokedex.set_owned(pkmn.species)
  $player.pokedex.register(pkmn) if see_form
  # Show Pokédex entry for new species if it hasn't been owned before
  if Settings::SHOW_NEW_SPECIES_POKEDEX_ENTRY_MORE_OFTEN && see_form && !was_owned && $player.has_pokedex
    pbMessage(_INTL("The Pokémon's data was added to the Pokédex."))
    $player.pokedex.register_last_seen(pkmn)
    pbFadeOutIn {
      scene = PokemonPokedexInfo_Scene.new
      screen = PokemonPokedexInfoScreen.new(scene)
      screen.pbDexEntry(pkmn.species)
    }
  end
  # Add the Pokémon
  pbStorePokemon(pkmn)
  return true
end

#===============================================================================
# pbStorePokemon(pkmn) from Essentials Hotfixes, but if you replace the first
#pokemon in your party with what you just caught, it doesn't put it at the back
#of the party
#===============================================================================
module Battle::CatchAndStoreMixin
  def pbStorePokemon(pkmn)
    #reset variable
    @added_to_party = false
    
    # Nickname the Pokémon (unless it's a Shadow Pokémon)
    if !pkmn.shadowPokemon?
      if $PokemonSystem.givenicknames == 0 &&
         pbDisplayConfirm(_INTL("Would you like to give a nickname to {1}?", pkmn.name))
        nickname = @scene.pbNameEntry(_INTL("{1}'s nickname?", pkmn.speciesName), pkmn)
        pkmn.name = nickname
      end
    end
		# setting initial values #by low
		if $player.difficulty_mode?("hard")
			pkmn.obtain_method = 4 if pbIsBadPokemon?(pkmn)
			if !$game_switches[NOINITIALVALUES]
				if pbDisplayConfirm(_INTL("Would you like to set initial values for {1}?", pkmn.name))
					# choosing an ability
					abils = pkmn.getAbilityList
					commands = []
					cmd = 0
					for i in abils
						next if i[1] > 1 # only natural abilities
						commands.push(GameData::Ability.get(i[0]).name)
						cmd = commands.length - 1 if pkmn.ability_id == i[0]
					end
					cmd = scene.pbShowCommands(_INTL("Choose an ability."), commands, cmd)
					if cmd < 0
						#nothing
					else
						pkmn.ability_index = abils[cmd][1]
						pkmn.ability = nil
					end
					
					# choosing natures
					commands = []
					ids = []
					naturenum = 0
					GameData::Nature.each do |nature|
						if nature.stat_changes.length == 0
							commands.push(_INTL("{1} (---)", nature.real_name))
						else
							plus_text = ""
							minus_text = ""
							nature.stat_changes.each do |change|
								if change[1] > 0
									plus_text += "/" if !plus_text.empty?
									plus_text += GameData::Stat.get(change[0]).name_brief
								elsif change[1] < 0
									minus_text += "/" if !minus_text.empty?
									minus_text += GameData::Stat.get(change[0]).name_brief
								end
							end
							commands.push(_INTL("{1} (+{2}, -{3})", nature.real_name, plus_text, minus_text))
						end
						ids.push(nature.id)
						naturenum+=1
					end
					commands.push(_INTL("Cancel"))
					cmd = scene.pbShowCommands(_INTL("Choose a nature."), commands, cmd)
					if cmd < 0
						#nothing
					else
						pkmn.nature = ids[cmd]
						pkmn.calc_stats
					end
					
					# choosing hidden power type
					commands = []
					types = []
					GameData::Type.each do |t|
						if !t.pseudo_type && ![:FAIRY, :SHADOW].include?(t.id)
							commands.push(t.name)
							types.push(t.id) 
					 end
					end
					commands.push(_INTL("Cancel"))
					cmd = types.index(pkmn.hptype) || 0
					cmd = pbMessage(_INTL("Choose the type of {1}'s Hidden Power.",pkmn.name), commands, -1, nil, cmd)
					if cmd >=0 && cmd<types.length && pkmn.hptype != types[cmd]
						pkmn.hptype = types[cmd]
						scene.pbDisplay(_INTL("{1}'s Hidden Power has been set to {2}.",pkmn.name, pkmn.hptype))
					else
						# canceled
					end
				end
			end
		end
    # Store the Pokémon
    if pbPlayer.party_full? && (@sendToBoxes == 0 || @sendToBoxes == 2)   # Ask/must add to party
      cmds = [_INTL("Add to your party"),
              _INTL("Send to a Box"),
              _INTL("See {1}'s summary", pkmn.name),
              _INTL("Check party")]
      cmds.delete_at(1) if @sendToBoxes == 2
      loop do
        cmd = pbShowCommands(_INTL("Where do you want to send {1} to?", pkmn.name), cmds, 99)
        break if cmd == 99   # Cancelling = send to a Box
        cmd += 1 if cmd >= 1 && @sendToBoxes == 2
        case cmd
        when 0   # Add to your party
          pbDisplay(_INTL("Choose a Pokémon in your party to send to your Boxes."))
          party_index = -1
          @scene.pbPartyScreen(0, (@sendToBoxes != 2), 1) { |idxParty, _partyScene|
            party_index = idxParty
            next true
          }
          next if party_index < 0   # Cancelled
          party_size = pbPlayer.party.length
          # Send chosen Pokémon to storage
          # NOTE: This doesn't work properly if you catch multiple Pokémon in
          #       the same battle, because the code below doesn't alter the
          #       contents of pbParty(0), only pbPlayer.party. This means that
          #       viewing the party in battle after replacing a party Pokémon
          #       with a caught one (which is possible if you've caught a second
          #       Pokémon) will not show the first caught Pokémon in the party
          #       but will still show the boxed Pokémon in the party. Correcting
          #       this would take a surprising amount of code, and it's very
          #       unlikely to be needed anyway, so I'm ignoring it for now.
          
          #added by Gardenette
          #get the current party
          partyArray = []
          pbPlayer.party.length.times do |i|
            partyArray[i] = pbPlayer.party[i]
          end
          
          send_pkmn = pbPlayer.party[party_index]
          stored_box = @peer.pbStorePokemon(pbPlayer, send_pkmn)
          #pbPlayer.party.delete_at(party_index)
          
          #added by Gardenette
          #set party members
          pbPlayer.party.length.times do |i|
            #pkmn is the pokemon the player just caught and decided to put in
            #their party
            if partyArray[i] == pbPlayer.party[party_index]
              pbPlayer.party[i] = pkmn
            else
              pbPlayer.party[i] = partyArray[i]
            end
          end
          
          #set variable for whether the pokemon was added to the party
          @added_to_party = true
          
          box_name = @peer.pbBoxName(stored_box)
          pbDisplayPaused(_INTL("{1} has been sent to Box \"{2}\".", send_pkmn.name, box_name))
          # Rearrange all remembered properties of party Pokémon
          (party_index...party_size).each do |idx|
            if idx < party_size - 1
              @initialItems[0][idx] = @initialItems[0][idx + 1]
              $game_temp.party_levels_before_battle[idx] = $game_temp.party_levels_before_battle[idx + 1]
              $game_temp.party_critical_hits_dealt[idx] = $game_temp.party_critical_hits_dealt[idx + 1]
              $game_temp.party_direct_damage_taken[idx] = $game_temp.party_direct_damage_taken[idx + 1]
							# the big funny #by low
              $game_temp.party_speed_boost_number[idx] = $game_temp.party_speed_boost_number[idx + 1]
              $game_temp.party_berries_eaten_number[idx] = $game_temp.party_berries_eaten_number[idx + 1]
              $game_temp.party_fly_turns_number[idx] = $game_temp.party_fly_turns_number[idx + 1]
              $game_temp.party_dead_bananas[idx] = $game_temp.party_dead_bananas[idx + 1]
							#
            else
              @initialItems[0][idx] = nil
              $game_temp.party_levels_before_battle[idx] = nil
              $game_temp.party_critical_hits_dealt[idx] = nil
              $game_temp.party_direct_damage_taken[idx] = nil
							# the big funny #by low
              $game_temp.party_speed_boost_number[idx] = nil 
              $game_temp.party_berries_eaten_number[idx] = nil
              $game_temp.party_fly_turns_number[idx] = nil
              $game_temp.party_dead_bananas[idx] = nil
							#
            end
          end
          break
        when 1   # Send to a Box
          break
        when 2   # See X's summary
          pbFadeOutIn {
            summary_scene = PokemonSummary_Scene.new
            summary_screen = PokemonSummaryScreen.new(summary_scene, true)
            summary_screen.pbStartScreen([pkmn], 0)
          }
        when 3   # Check party
          @scene.pbPartyScreen(0, true, 2)
        end
      end
    end
    
    if @added_to_party
      #do nothing extra
    else
      # Store as normal (add to party if there's space, or send to a Box if not)
      stored_box = @peer.pbStorePokemon(pbPlayer, pkmn)
      if stored_box < 0
        pbDisplayPaused(_INTL("{1} has been added to your party.", pkmn.name))
        @initialItems[0][pbPlayer.party.length - 1] = pkmn.item_id if @initialItems
        return
      end
      # Messages saying the Pokémon was stored in a PC box
      box_name = @peer.pbBoxName(stored_box)
      pbDisplayPaused(_INTL("{1} has been sent to Box \"{2}\"!", pkmn.name, box_name))
    end
  end #of method
end #of 

#===============================================================================
# Misc. Extras
#===============================================================================
def pbFishing101
  pbMessage(_INTL("To fish, walk up to a body of water and use your fishing rod of choice from your bag in the 'key items' pocket. Then... wait..."))
  pbMessage(_INTL("You can also register a fishing rod and use it by selecting it from the ready menu. Press {1} to open the ready menu.",$PokemonSystem.game_controls.find{|c| c.control_action=="Action"}.key_name))
end

#===============================================================================
# Draw Happiness in Summary Screen
#===============================================================================
class PokemonSummary_Scene
  def drawPageTwo
    overlay = @sprites["overlay"].bitmap
    memo = ""
    # Write nature
    showNature = !@pokemon.shadowPokemon? || @pokemon.heartStage <= 3
    if showNature
      natureName = @pokemon.nature.name
      memo += _INTL("<c3=F83820,E09890>{1}<c3=404040,B0B0B0> nature.\n", natureName)
    end
    # Write date received
    if @pokemon.timeReceived
      date  = @pokemon.timeReceived.day
      month = pbGetMonthName(@pokemon.timeReceived.mon)
      year  = @pokemon.timeReceived.year
      memo += _INTL("<c3=404040,B0B0B0>{1} {2}, {3}\n", date, month, year)
    end
    # Write map name Pokémon was received on
    mapname = pbGetMapNameFromId(@pokemon.obtain_map)
    mapname = @pokemon.obtain_text if @pokemon.obtain_text && !@pokemon.obtain_text.empty?
    mapname = _INTL("Faraway place") if nil_or_empty?(mapname)
    memo += sprintf("<c3=F83820,E09890>%s\n", mapname)
    # Write how Pokémon was obtained
    mettext = [_INTL("Met at Lv. {1}.", @pokemon.obtain_level),
               _INTL("Egg received."),
               _INTL("Traded at Lv. {1}.", @pokemon.obtain_level),
               "",
               _INTL("Had a fateful encounter at Lv. {1}.", @pokemon.obtain_level)][@pokemon.obtain_method]
    memo += sprintf("<c3=404040,B0B0B0>%s\n", mettext) if mettext && mettext != ""
    # If Pokémon was hatched, write when and where it hatched
    if @pokemon.obtain_method == 1
      if @pokemon.timeEggHatched
        date  = @pokemon.timeEggHatched.day
        month = pbGetMonthName(@pokemon.timeEggHatched.mon)
        year  = @pokemon.timeEggHatched.year
        memo += _INTL("<c3=404040,B0B0B0>{1} {2}, {3}\n", date, month, year)
      end
      mapname = pbGetMapNameFromId(@pokemon.hatched_map)
      mapname = _INTL("Faraway place") if nil_or_empty?(mapname)
      memo += sprintf("<c3=F83820,E09890>%s\n", mapname)
      memo += _INTL("<c3=404040,B0B0B0>Egg hatched.\n")
    else
      memo += "\n"   # Empty line
    end
    # Write characteristic
    if showNature # the gibberish on the middle is to make it blue colored
			memo += _INTL("\Hidden Power:<r><c3=1870D8,88A8D0>{1}<c3=404040,B0B0B0>\n",@pokemon.hptype) #by low
    end #of if show nature
		#draw happiness under nature message
    memo += _INTL("\nHappiness:<r>[{1}/255]\n",@pokemon.happiness)
    
    #drawing hearts
    imagepos = []
    grayHeart = sprintf("Graphics/Pictures/Summary/grayheart")
    pinkHeart = sprintf("Graphics/Pictures/Summary/heart")
    
    i = 0
    5.times do
      #draw all possible hearts but grayed out
      imagepos.push([grayHeart, 240+i, Graphics.height-44])
      i += 36
    end
    
    #max happiness is 255
    #first heart     50
    #second heart   100
    #third heart    150
    #fourth heart   200
    #fifth heart    255
    
    #draw hearts based on happiness
    if @pokemon.happiness >= 50
      imagepos.push([pinkHeart, 240, Graphics.height-44])
    end
    if @pokemon.happiness >= 100
      imagepos.push([pinkHeart, 276, Graphics.height-44])
    end
    if @pokemon.happiness >= 150
      imagepos.push([pinkHeart, 312, Graphics.height-44])
    end
    if @pokemon.happiness >= 200
      imagepos.push([pinkHeart, 348, Graphics.height-44])
    end
    if @pokemon.happiness >= 255
      imagepos.push([pinkHeart, 384, Graphics.height-44])
    end
    
    # Draw all images
    pbDrawImagePositions(overlay, imagepos)
    
    # Write all text
    drawFormattedTextEx(overlay, 232, 86, 268, memo)
  end #of draw page two
end #of class

#===============================================================================
# Gardenette's ItemLevel Evolution Method
#===============================================================================
#to define an ItemLevel evolution, format the pokemon's evolution in pokemon.txt
#like so: MAYZMEN,ItemLevel,SUNSTONE_35,BLAZEA,ItemLevel,FIRESTONE_35

GameData::Evolution.register({
  :id            => :ItemLevel,	#method of evolution put in pokemon.txt
  :parameter     => String, #take in a string so SUNSTONE_30 in pokemon.txt does
  #not crash the game
  #use_item_proc allows use to check for the SUNSTONE being used (I think)
  :use_itemlevel_proc => proc { |pkmn, parameter, item|
  
  #get the level from the string
  array = parameter
  for i in 0...array.length
    if array[i] == "_"
      #found the separator
      separatorPosition = i
    end
  end
  
  #required item to use on pokemon
  requiredItem = array[0,separatorPosition]
  
  if array[separatorPosition+1,array.length] != ""
    #if the level part of the string is not empty, set the level to the result
    #required level before item will evolve pokemon
    requiredLevel = array[separatorPosition+1,array.length]
  else
    #level is invalid, so set level requirement to 1
    #required level before item will evolve pokemon
    requiredLevel = 1
  end
    if pkmn.level >= requiredLevel.to_i
			next item == requiredItem
		end
  }
})

class Pokemon
#added by Gardenette
  def check_evolution_on_use_item(item_used)
    return check_evolution_internal { |pkmn, new_species, method, parameter|
      if method.to_s == "ItemLevel"
        array = parameter
        for i in 0...array.length
          if array[i] == "_"
            #found the separator
            @separatorPosition = i
          end
        end
        requiredItem = array[0,@separatorPosition]
        if array[@separatorPosition+1,array.length] != ""
          #if the level part of the string is not empty, set the level to the result
          requiredLevel = array[@separatorPosition+1,array.length].to_i
        else
          #level is invalid, so set level requirement to 1
          requiredLevel = 1
        end
        if level >= requiredLevel && item_used.to_s == requiredItem
          success = true
        end
      else
        success = GameData::Evolution.get(method).call_use_item(pkmn, parameter, item_used)
      end
      next (success) ? new_species : nil
    }
  end #of def check_evolution_on_use_item(item_used)
end #of class Pokemon

class PokemonBag_Scene
  def pbUpdateAnnotation
    itemwindow = @sprites["itemlist"]
    item = itemwindow.item
    itm = GameData::Item.get(item) if item
    if @bag.last_viewed_pocket == 1 && item #Items Pocket
      annotations = nil
      annotations = []
      if itm.is_evolution_stone?
        for i in $player.party
          #elig = i.check_evolution_on_use_item(itm)
          elig = i.check_evolution_on_use_item(item)
          annotations.push((elig) ? _INTL("ABLE") : _INTL("UNABLE")) #this line is causing issues
        end
      else
        for i in 0...Settings::MAX_PARTY_SIZE
          @sprites["pokemon#{i}"].text = annotations[i] if  annotations
        end
      end
      for i in 0...Settings::MAX_PARTY_SIZE
        @sprites["pokemon#{i}"].text = annotations[i] if  annotations
      end
    elsif @bag.last_viewed_pocket == 4 && item #TMs Pocket
      annotations = nil
      annotations = []
      if itm.is_machine?
        machine = itm.move
        move = GameData::Move.get(machine).id
        movelist = nil
        if movelist!=nil && movelist.is_a?(Array)
          for i in 0...movelist.length
            movelist[i] = GameData::Move.get(movelist[i]).id
          end
        end
        $player.party.each_with_index do |pkmn, i|
          if pkmn.egg?
            annotations[i] = _INTL("UNABLE")
          elsif pkmn.hasMove?(move)
            annotations[i] = _INTL("LEARNED")
          else
            species = pkmn.species
            if movelist && movelist.any? { |j| j == species }
              # Checked data from movelist given in parameter
              annotations[i] = _INTL("ABLE")
            elsif pkmn.compatible_with_move?(move)
              # Checked data from Pokémon's tutor moves in pokemon.txt
              annotations[i] = _INTL("ABLE")
            else
              annotations[i] = _INTL("UNABLE")
            end
          end
        end
      else
        for i in @party
          annotations.push((elig) ? _INTL("ABLE") : _INTL("UNABLE"))
        end
      end
      for i in 0...Settings::MAX_PARTY_SIZE
        @sprites["pokemon#{i}"].text = annotations[i] if  annotations
      end
    else #Others, only show HP
      for i in 0...Settings::MAX_PARTY_SIZE
        @sprites["pokemon#{i}"].text = nil if @sprites["pokemon#{i}"].text 
      end
    end
  end
end #of class PokemonBag_Scene

class PokemonPartyPanel < Sprite
  def refresh_evoreqs
    return if @pokemon.egg? || @evoreqs.nil?
    # [new_species, item[optional]
    @evoreqs.clear
    # [new_species, method, parameter, boolean]
    GameData::Species.get(@pokemon.species).get_evolutions(true).each do |evo|
      case evo[1].to_s
      when "TradeSpecies"
        # menu handler shouldnt care what species it requires since its checked here
        # its not like you lose the mon or anything
        @evoreqs.push([evo[0], nil]) if $player.has_species?(evo[2])
      when "Item"
        @evoreqs.push([evo[0], evo[2]]) if $bag.has?(evo[2]) && @pokemon.check_evolution_on_use_item(evo[2])
      when "ItemLevel"
        array = evo[2]
        for i in 0...array.length
          if array[i] == "_"
            #found the separator
            separatorPosition = i
          end
        end
  
        #required item to use on pokemon
        requiredItem = array[0,separatorPosition]
  
        if array[separatorPosition+1,array.length] != ""
          #if the level part of the string is not empty, set the level to the result
          #required level before item will evolve pokemon
          requiredLevel = array[separatorPosition+1,array.length]
        else
          #level is invalid, so set level requirement to 1
          #required level before item will evolve pokemon
          requiredLevel = 1
        end
        @evoreqs.push([evo[0], requiredItem]) if $bag.has?(requiredItem) && @pokemon.level >= requiredLevel.to_i && @pokemon.check_evolution_on_use_item(requiredItem)
      when /\ATrade/
        # technically should pass a Pokemon object but if that ever becomes relevant something must have gone wrong
        @evoreqs.push([evo[0], evo[2]]) if @pokemon.check_evolution_on_trade(nil)
      else
        @evoreqs.push([evo[0], nil]) if @pokemon.check_evolution_on_level_up
      end
    end
  end
end #of class PokemonPartyPanel < Sprite


#===============================================================================
# Stops Cancellation of Evolving when Using Item to Trigger (Evolve from Party Menu)
#===============================================================================
MenuHandlers.add(:party_menu, :evolve, {
  "name"      => [_INTL("Evolve"),1],
  "order"     => 39,
  "condition" => proc { |screen, party, party_idx| next !screen.scene.all_evoreqs[party_idx].empty? },
  "effect"    => proc { |screen, party, party_idx|
    evoreqs = screen.scene.all_evoreqs[party_idx]
    case evoreqs.length
    when 0
      pbDisplay(_INTL("This Pokémon can't evolve."))
      next
    when 1
      evoreq = evoreqs[0]
    else
      evoreq = evoreqs[screen.scene.pbShowCommands(
        _INTL("Which species would you like to evolve into?"),
        evoreqs.map { |req| GameData::Species.get(req[0]).real_name }
      )]
    end
    if evoreq[1] # requires an item
      itemname = GameData::Item.get(evoreq[1]).name
      next unless @scene.pbConfirmMessage(_INTL("This will consume a {1}. Do you want to continue?", itemname))
      $bag.remove(evoreq[1])
    end
    pbFadeOutInWithMusic {
      evo = PokemonEvolutionScene.new
      evo.pbStartScreen(party[party_idx], evoreq[0])
      #fixed by Gardenette - can't cancel stone evos now
      if evoreq[1]
        evo.pbEvolution(false) #can't cancel evolving, item consumed
      else
        evo.pbEvolution
      end
      evo.pbEndScreen
      screen.pbRefresh
    }
  }
})

#===============================================================================
# Change mart buy screen item text from white to black
#===============================================================================
class PokemonMart_Scene
  def pbStartBuyOrSellScene(buying, stock, adapter)
    # Scroll right before showing screen
    pbScrollMap(6, 5, 5)
    @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
    @viewport.z = 99999
    @stock = stock
    @adapter = adapter
    @sprites = {}
    @sprites["background"] = IconSprite.new(0, 0, @viewport)
    @sprites["background"].setBitmap("Graphics/Pictures/martScreen")
    @sprites["icon"] = ItemIconSprite.new(36, Graphics.height - 50, nil, @viewport)
    winAdapter = buying ? BuyAdapter.new(adapter) : SellAdapter.new(adapter)
    @sprites["itemwindow"] = Window_PokemonMart.new(
      stock, winAdapter, Graphics.width - 316 - 16, 10, 330 + 16, Graphics.height - 124
    )
    @sprites["itemwindow"].viewport = @viewport
    @sprites["itemwindow"].index = 0
    @sprites["itemwindow"].refresh
    @sprites["itemtextwindow"] = Window_UnformattedTextPokemon.newWithSize(
      "", 64, Graphics.height - 96 - 16, Graphics.width - 64, 128, @viewport
    )
    pbPrepareWindow(@sprites["itemtextwindow"])
    #@sprites["itemtextwindow"].baseColor = Color.new(248, 248, 248)
    #@sprites["itemtextwindow"].shadowColor = Color.new(0, 0, 0)
    @sprites["itemtextwindow"].baseColor = Color.new(80,80,88)
    @sprites["itemtextwindow"].shadowColor = Color.new(160,160,168)   
    
    @sprites["itemtextwindow"].windowskin = nil
    @sprites["helpwindow"] = Window_AdvancedTextPokemon.new("")
    pbPrepareWindow(@sprites["helpwindow"])
    @sprites["helpwindow"].visible = false
    @sprites["helpwindow"].viewport = @viewport
    pbBottomLeftLines(@sprites["helpwindow"], 1)
    @sprites["moneywindow"] = Window_AdvancedTextPokemon.new("")
    pbPrepareWindow(@sprites["moneywindow"])
    @sprites["moneywindow"].setSkin("Graphics/Windowskins/goldskin")
    @sprites["moneywindow"].visible = true
    @sprites["moneywindow"].viewport = @viewport
    @sprites["moneywindow"].x = 0
    @sprites["moneywindow"].y = 0
    @sprites["moneywindow"].width = 190
    @sprites["moneywindow"].height = 96
    @sprites["moneywindow"].baseColor = Color.new(88, 88, 80)
    @sprites["moneywindow"].shadowColor = Color.new(168, 184, 184)
    @sprites["qtywindow"] = Window_AdvancedTextPokemon.new("")
    pbPrepareWindow(@sprites["qtywindow"])
    @sprites["qtywindow"].setSkin("Graphics/Windowskins/goldskin")
    @sprites["qtywindow"].viewport = @viewport
    @sprites["qtywindow"].width = 190
    @sprites["qtywindow"].height = 64
    @sprites["qtywindow"].baseColor = Color.new(88, 88, 80)
    @sprites["qtywindow"].shadowColor = Color.new(168, 184, 184)
    @sprites["qtywindow"].text = _INTL("In Bag:<r>{1}", @adapter.getQuantity(@sprites["itemwindow"].item))
    @sprites["qtywindow"].y    = Graphics.height - 102 - @sprites["qtywindow"].height
    pbDeactivateWindows(@sprites)
    @buying = buying
    pbRefresh
    Graphics.frame_reset
  end
end

#===============================================================================
# Show animation on event
#===============================================================================
def pbOverworldAnimation(event, id, tinting = false)
  if event.is_a?(Array)
    sprite = nil
    done = []
    event.each do |i|
      next if done.include?(i.id)
      spriteset = $scene.spriteset(i.map_id)
      sprite ||= spriteset&.addUserAnimation(id, i.x, i.y, tinting, 2)
      done.push(i.id)
    end
  else
    spriteset = $scene.spriteset(event.map_id)
    sprite = spriteset&.addUserAnimation(id, event.x, event.y, tinting, 2)
  end
  until sprite.disposed?
    Graphics.update
    Input.update
    pbUpdateSceneMap
  end
end


#===============================================================================
# Trigger on hour update
#===============================================================================
EventHandlers.add(:on_frame_update, :hourly_trigger, proc {
  EventHandlers.trigger(:on_hour_change) if pbGetTimeNow.min == 0 && pbGetTimeNow.sec == 0
})

EventHandlers.add(:on_hour_change, :test, proc {
  #do whatever is needed every hour
})

#===============================================================================
# Ceiba show Pokemon in Intro
#===============================================================================
def pbCeibaShowStarters
  pbMessageCeibaShowStarters("\\xn[Ceiba]I'll be away for a few weeks, so I was wondering if you would like to take care of these Pokémon for me while I'm gone.")
end #pbCeibaShowStarters

def pbMessageCeibaShowStarters(message, commands = nil, cmdIfCancel = 0, skin = nil, defaultCmd = 0, &block)
  ret = 0
  msgwindow = pbCreateMessageWindow(nil, skin)
  
  commands = [_INTL("Of course!"), _INTL("Umm, sure?")]
  
  if commands
    ret = pbMessageDisplay(msgwindow, message, true,
                           proc { |msgwindow|
                           
                           pbCommonEvent(14)
                           
                             next Kernel.pbShowCommands(msgwindow, commands, cmdIfCancel, defaultCmd, &block)
                           }, &block)
  else
    pbMessageDisplay(msgwindow, message, &block)
  end
  pbDisposeMessageWindow(msgwindow)
  Input.update
  return ret
end

#===============================================================================
# Control Weather with Switches
#===============================================================================
# Set up various data related to the new map
EventHandlers.add(:on_enter_map, :setup_new_map,
  proc { |old_map_id|   # previous map ID, is 0 if no map ID
    # Record new Teleport destination
    new_map_metadata = $game_map.metadata
    if new_map_metadata&.teleport_destination
      $PokemonGlobal.healingSpot = new_map_metadata.teleport_destination
    end
    # End effects that apply only while on the map they were used
    $PokemonMap&.clear
    # Setup new wild encounter tables
    $PokemonEncounters&.setup($game_map.map_id)
    # Record the new map as having been visited
    $PokemonGlobal.visitedMaps[$game_map.map_id] = true
    # Set weather if new map has weather
    next if old_map_id == 0 || old_map_id == $game_map.map_id
    next if !new_map_metadata || !new_map_metadata.weather

    #added by Gardenette with advice from Maruno
    #dismiss weather change if map ID is San Cerigold and game switch for
    #festival done is true
    next if $game_map.map_id == 4 && $game_switches[91]
    
    #dismiss weather change if map ID is San Cerigold Cemetery and game switch
    #for festival done is true
    next if $game_map.map_id == 5 && $game_switches[91]
    
    map_infos = pbLoadMapInfos
    if $game_map.name == map_infos[old_map_id].name
      old_map_metadata = GameData::MapMetadata.try_get(old_map_id)
      next if old_map_metadata&.weather
    end
    new_weather = new_map_metadata.weather
    $game_screen.weather(new_weather[0], 9, 0) if rand(100) < new_weather[1]
  }
)

#===============================================================================
# Outfit-related
#===============================================================================
#===============================================================================
# Pokecenter Animations (to account for player outfits)
#===============================================================================
def playCenterAnimGivePkmn
  characterGraphic = "pokecenter_"
  if $Trainer.male?
    characterGraphic = characterGraphic + "boy"
  else
    characterGraphic = characterGraphic + "girl"
  end

  if $player.outfit > 0
    characterGraphic = characterGraphic + "_#{$player.outfit}"
  end

  charset = pbGetPlayerCharset(GameData::PlayerMetadata.get($player.character_ID).walk_charset, nil, true)

  pbMoveRoute($game_player, [
    #turn down
    PBMoveRoute::TurnDown,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 0,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 1,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 0,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 0,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 2,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 3,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, charset, 0, 8, 0,
    #turn up
    PBMoveRoute::TurnUp,
  ])
end

def playCenterAnimTakePkmn
  characterGraphic = "pokecenter_"
  if $Trainer.male?
    characterGraphic = characterGraphic + "boy"
  else
    characterGraphic = characterGraphic + "girl"
  end

  if $player.outfit > 0
    characterGraphic = characterGraphic + "_#{$player.outfit}"
  end

  charset = pbGetPlayerCharset(GameData::PlayerMetadata.get($player.character_ID).walk_charset, nil, true)

  pbMoveRoute($game_player, [
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 0,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 1,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 2,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 3,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 0,
    #turn down
    PBMoveRoute::TurnDown,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 1,
    PBMoveRoute::Wait, 3,
    PBMoveRoute::Graphic, characterGraphic, 0, 2, 0,
    PBMoveRoute::Wait, 3,
    #turn up
    PBMoveRoute::TurnUp,
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 0,
    PBMoveRoute::Graphic, charset, 0, 8, 0,
  ])
end

#===============================================================================
# Climbing
#===============================================================================
def pbClimbOn
  if $Trainer.male?
    characterGraphic = "HOMERO_CLIMBING"
  else
    characterGraphic = "PEPA_CLIMBING"
  end

  if $player.outfit > 0
    characterGraphic = characterGraphic + "_#{$player.outfit}"
  end

  pbMoveRoute($game_player, [
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 0,
  ])
end

def pbClimbOff
  characterGraphic = pbGetPlayerCharset(GameData::PlayerMetadata.get($player.character_ID).walk_charset, nil, true)
  pbMoveRoute($game_player, [
    PBMoveRoute::Graphic, characterGraphic, 0, 8, 0,
  ])
end

#===============================================================================
# Crash Prevention
#===============================================================================
#to prevent a crash with save files that were created when my Tutorial Tips existed
class Tips
end

#===============================================================================
# Change Pkmn in Ranch Yard
#===============================================================================
#change the pokemon in the Asterado Ranch backyard
#takes event numbers as arguments
def pbChangeRanchPkmn(pkmnEvent1=nil, pkmnEvent2=nil)
  #get the pkmn currently deposited into the daycare
  #if DayCare.count > 0
  #  DayCare.get_details(0, 3, 4)
  #end
  
  #pkmn1
  if !$PokemonGlobal.day_care[0].pokemon.nil?
    pkmn1 = $PokemonGlobal.day_care[0].pokemon

    #get the pkmn form
    #if form is greater than 0, set pkmn_genderform to species_formNumber so the
    #file_path goes to the correct iteration of that species
    if pkmn1.form > 0
      pkmn_genderform = (_INTL("{1}_{2}",pkmn1.species,pkmn1.form))
    else
      pkmn_genderform = pkmn1.species
    end

    #if the pokemon has a different form based on gender 
    if pkmn1.species == :M_ROSELIA || pkmn1.species == :M_ROSERADE
      if pkmn1.gender > 0
        #the pokemon is female
        pkmn_genderform = (_INTL("{1}_female",pkmn1.species))
      else
        pkmn_genderform = pkmn1.species
      end
    end

    if pkmn1.shiny?
      #set path to followers shiny
      file_path = sprintf("Followers Shiny/%s", pkmn_genderform)
    else
      #set path to followers
      file_path = sprintf("Followers/%s", pkmn_genderform)
    end

    #changes the event number (like event 1, event 2, etc. on the map
    #into the graphic specified
    pbMoveRoute($game_map.events[pkmnEvent1], [
      PBMoveRoute::Graphic, file_path, 0, 2, 0,
      PBMoveRoute::StepAnimeOn,
      PBMoveRoute::ThroughOff
    ])
  end #if !$PokemonGlobal.day_care[0].nil?

  #pkmn2
  if !$PokemonGlobal.day_care[1].pokemon.nil?
    pkmn2 = $PokemonGlobal.day_care[1].pokemon

    #get the pkmn form
    #if form is greater than 0, set pkmn_genderform to species_formNumber so the
    #file_path goes to the correct iteration of that species
    if pkmn2.form > 0
      pkmn_genderform = (_INTL("{1}_{2}",pkmn2.species,pkmn2.form))
    else
      pkmn_genderform = pkmn2.species
    end

    #if the pokemon has a different form based on gender 
    if pkmn2.species == :M_ROSELIA || pkmn2.species == :M_ROSERADE
      if pkmn2.gender > 0
        #the pokemon is female
        pkmn_genderform = (_INTL("{1}_female",pkmn2.species))
      else
        pkmn_genderform = pkmn2.species
      end
    end

    if pkmn2.shiny?
      #set path to followers shiny
      file_path = sprintf("Followers Shiny/%s", pkmn_genderform)
    else
      #set path to followers
      file_path = sprintf("Followers/%s", pkmn_genderform)
    end

    #changes the event number (like event 1, event 2, etc. on the map
    #into the graphic specified
    pbMoveRoute($game_map.events[pkmnEvent2], [
      PBMoveRoute::Graphic, file_path, 0, 2, 0,
      PBMoveRoute::StepAnimeOn,
      PBMoveRoute::ThroughOff
    ])
  end #if !$PokemonGlobal.day_care[0].nil?
end #def pbChangeRanchPkmn

def talkToRanchPkmn(daycareSlot)
  pkmn = $PokemonGlobal.day_care[daycareSlot].pokemon
  return if pkmn.nil?
  species = pkmn.species.to_s
	pbSEPlay("Cries/"+species,100)
  
  
  #say things based on how much pkmn gets along with partner, how many levels it's gained, etc.
  compat = $PokemonGlobal.day_care.get_compatibility
  levelsGained = $PokemonGlobal.day_care[daycareSlot].level_gain

  #pbMessage(_INTL("{1} seems like it would rather be adventuring with you.", pkmn.name))

chance = rand(5)
case chance
when 0
  #comment based on levels gained
  if levelsGained <= 0
    pbMessage(_INTL("{1} is training to be the very best!", pkmn.name))
  elsif levelsGained.between?(1,5)
    pbMessage(_INTL("{1} wants to show you how strong it's gotten!", pkmn.name))
  else
    pbMessage(_INTL("{1} is ready for another adventure with you.", pkmn.name))
  end
when 1
  #comment based on compatibility with other pkmn in daycare slot
  case compat
  when 0
    #0 - rather play with other pkmn
    pbMessage(_INTL("{1} seems very content.", pkmn.name))
  when 1
    #1 - don't like each other much
    pbMessage(_INTL("{1} is daydreaming.", pkmn.name))
  when 2
    #2 - get along
    pbMessage(_INTL("{1} seems to be having fun.", pkmn.name))
  when 3
    #3 - get along very well
    pbMessage(_INTL("{1} looks like it could stay here forever.", pkmn.name))
  end
when 2
  pbMessage(_INTL("{1} seems very content.", pkmn.name))
when 3
  pbMessage(_INTL("{1} is thinking about how kind Grandma is.", pkmn.name))
when 4
  pbMessage(_INTL("{1} is drooling and thinking about Grandpa's homemade Pokémon food.", pkmn.name))
end
  
  #levelsGained = $PokemonGlobal.day_care[daycareSlot].level_gain
  #print levelsGained
  #pbMessage(_INTL("{1} seems happy at the moment.", pkmn.name))

end

#-----------------------------------------------------------------------------
# * Set Move Route - edited to take into account multiple followers
#-----------------------------------------------------------------------------
#use like so:
#follower_move_route("Reine")
def command_209(name=nil)
  character = get_character(@parameters[0])
  if @follower_move_route
    #character = Followers.get(@follower_move_route_id)
    character = $game_temp.followers.get_follower_by_name(name)
    @follower_move_route = false
    @follower_move_route_id = nil
  end
  return true if character.nil?
  character.force_move_route(@parameters[1])
  return true
end

#-----------------------------------------------------------------------------
# * Get event that triggered this code
#-----------------------------------------------------------------------------
def getThisEvent
  return pbMapInterpreter.get_character(0)
end #def getThisEvent

#-----------------------------------------------------------------------------
# * Discard all instance variables that are not set to nil. Otherwise, the trash collector will not reset it in the current game session
#-----------------------------------------------------------------------------
def pbDiscardInstanceVariables(instanceName = nil)
  instanceName = self if instanceName.nil?
  instanceName.instance_variables.each do |sym|
    instanceName.instance_variable_set(sym, nil) 
    instanceName.remove_instance_variable(sym)
  end
end #def pbDiscardInstanceVariables


#-----------------------------------------------------------------------------
# * Crustang Paint Job
#-----------------------------------------------------------------------------
CRUSTANG_PAINTJOB_COST = 2000
def crustangPaintJobNPC
  $game_variables[36] = 0

  pbChooseTradablePokemon(36, 37,
		proc { |pkmn| pkmn.isSpecies?(:CRUSTANG) }
	)
  pkmn = $player.party[$game_variables[36]]
  if $game_variables[36] == -1
    pbMessage(_INTL("Let me know if you ever want a paint job!"))
    return
  else
    choices = [
      _INTL("Classic"), #0
      _INTL("Orange"), #1
      _INTL("Yellow"), #2
      _INTL("Green"), #3
      _INTL("Blue"), #4
      _INTL("Indigo"), #5
      _INTL("Purple"), #6
      _INTL("Hot Pink"), #7
      _INTL("Black"), #8
      _INTL("White"), #9
      _INTL("Nevermind")
    ]

    loop do
      new_form = pbMessage(_INTL("Which style would you like?"), choices, choices.length)
      
      #the selection matches current paint job
      if new_form == pkmn.form
        pbMessage(_INTL("Looks like your #{pkmn.name} already has that paint job."))
        next #loop back to paint job choices
      end

      if new_form == -1 || new_form == choices.length-1
        pbMessage(_INTL("Let me know if you ever want a paint job!"))
        break
      end

      if pkmn.shiny?
        shinyPath = "Shiny/"
      else
        ""
      end
      filePath = "CrustangPaintJob/OW/#{shinyPath}CRUSTANG_#{new_form}"
      pbMessage(_INTL("\\f[#{filePath}]This is #{pkmn.name} \\c[1]when following you."))
    
      filePath = "CrustangPaintJob/Front/#{shinyPath}CRUSTANG_#{new_form}"
      pbMessage(_INTL("\\f[#{filePath}]This is #{pkmn.name} \\c[1]from the front."))

      filePath = "CrustangPaintJob/Back/#{shinyPath}CRUSTANG_#{new_form}"
      pbMessage(_INTL("\\f[#{filePath}]This is #{pkmn.name} \\c[1]from the back."))
      decision = pbConfirmMessage("\\c[2]Do you want this style?")
      
      if decision == false
        next #loop back to paint job choices
      end

      #change form
      pkmn.form = new_form
      #subtract money
      $player.money -= CRUSTANG_PAINTJOB_COST
      pbSEPlay("Mart buy item")
      pbWait(1)
      FollowingPkmn.refresh
      pbMessage(_INTL("Looking good!"))
      break
    end #loop do
  end #if $game_variables[36] == -1
end #def crustangPaintJobNPC

#-----------------------------------------------------------------------------
# * Player Receive Money (common for quest rewards)
#-----------------------------------------------------------------------------
def pbPlayerReceiveMoney(amount, multiplier=1)
  pbSEPlay("Mart buy item", 80)
  amount = (amount * multiplier)
  pbMessage("\\PN received $#{amount}!")
  $player.money += amount
end #def pbPlayerReceiveMoney

#==================================================================================
# Blacking out animation - edited to deregister partner trainer upon blacking out
#==================================================================================
def pbStartOver(gameover = false)
  if pbInBugContest?
    pbBugContestStartOver
    return
  end
  $stats.blacked_out_count += 1
  $player.heal_party
  if $PokemonGlobal.pokecenterMapId && $PokemonGlobal.pokecenterMapId >= 0
    if gameover
      pbMessage(_INTL("\\w[]\\wm\\c[8]\\l[3]After the unfortunate defeat, you scurry back to a Pokémon Center."))
    else
      pbMessage(_INTL("\\w[]\\wm\\c[8]\\l[3]You scurry back to a Pokémon Center, protecting your exhausted Pokémon from any further harm..."))
    end
    pbCancelVehicles
    #Followers.clear
    pbDeregisterPartner #added by Gardenette
    $game_switches[Settings::STARTING_OVER_SWITCH] = true
    $game_temp.player_new_map_id    = $PokemonGlobal.pokecenterMapId
    $game_temp.player_new_x         = $PokemonGlobal.pokecenterX
    $game_temp.player_new_y         = $PokemonGlobal.pokecenterY
    $game_temp.player_new_direction = $PokemonGlobal.pokecenterDirection
    $scene.transfer_player if $scene.is_a?(Scene_Map)
    $game_map.refresh
  else
    homedata = GameData::PlayerMetadata.get($player.character_ID)&.home
    homedata = GameData::Metadata.get.home if !homedata
    if homedata && !pbRgssExists?(sprintf("Data/Map%03d.rxdata", homedata[0]))
      if $DEBUG
        pbMessage(_ISPRINTF("Can't find the map 'Map{1:03d}' in the Data folder. The game will resume at the player's position.", homedata[0]))
      end
      $player.heal_party
      return
    end
    if gameover
      pbMessage(_INTL("\\w[]\\wm\\c[8]\\l[3]After the unfortunate defeat, you scurry back home."))
    else
      pbMessage(_INTL("\\w[]\\wm\\l[3]You scurry back home, protecting your exhausted Pokémon from any further harm..."))
    end
    if homedata
      pbCancelVehicles
      #Followers.clear
      #remove all followers except your following pkmn
      for follower in $PokemonGlobal.followers
        next if follower.name == "FollowingPkmn"
        $game_temp.followers.remove_follower_by_name(follower.name)
      end
      #check if Reine needs to follow
      if $game_switches[125] #Reine needs to follow
        $game_switches[126] = false
        $game_switches[127] = true
      end
      pbDeregisterPartner #added by Gardenette
      $game_switches[Settings::STARTING_OVER_SWITCH] = true
      $game_temp.player_new_map_id    = homedata[0]
      $game_temp.player_new_x         = homedata[1]
      $game_temp.player_new_y         = homedata[2]
      $game_temp.player_new_direction = homedata[3]
      $scene.transfer_player if $scene.is_a?(Scene_Map)
      $game_map.refresh
    else
      $player.heal_party
      pbDeregisterPartner #added by Gardenette
    end
  end
  pbEraseEscapePoint
end

class GardenUtil
#==================================================================================
# Show move animation on screen
#==================================================================================
#example of usage:
#self.showMoveAnimationOnScreen(:BLIZZARD, 5, 2)
def self.showMoveAnimationOnScreen(moveSymbol, userEventID, targetEventID)
  atself = false
  hitNum=0
  
  #get event object from eventID
  userEvent = $game_map.events[userEventID]
  targetEvent = $game_map.events[targetEventID]

  if userEventID == $game_player
    userXOnScreen = ScreenPosHelper.pbScreenX($game_player)
    userYOnScreen = ScreenPosHelper.pbScreenY($game_player)
  else
    userXOnScreen = ScreenPosHelper.pbScreenX(userEvent)
    userYOnScreen = ScreenPosHelper.pbScreenY(userEvent)
  end

  if targetEvent == $game_player
    targetXOnScreen = ScreenPosHelper.pbScreenX($game_player)
    targetYOnScreen = ScreenPosHelper.pbScreenY($game_player)
  else
    targetXOnScreen = ScreenPosHelper.pbScreenX(targetEvent)
    targetYOnScreen = ScreenPosHelper.pbScreenY(targetEvent)
  end

  move = GameData::Move.get(moveSymbol)
  $game_variables[2] = move
  $game_variables[4] = move.name
  moveID = GameData::Move.get(move)
  atself = move.target == GameData::Target.get(:User)

  @@moveAnimViewport = Viewport.new(0,0,Graphics.width,Graphics.height)
  @@moveAnimViewport.z = 999999
  @@moveAnimSprites = {}
  #create user and opponent sprites
  @@moveAnimSprites["pkmn"] = IconSprite.new(0, 0, @@moveAnimViewport)
  #@@moveAnimSprites["pkmn"].setBitmap("Graphics/Pictures/testfront")
  @@moveAnimSprites["pkmn"].x = userXOnScreen
  @@moveAnimSprites["pkmn"].y = userYOnScreen
  @@moveAnimSprites["opponent"] = IconSprite.new(0, 0, @@moveAnimViewport)
  #@@moveAnimSprites["opponent"].setBitmap("Graphics/Pictures/uparrow")
  @@moveAnimSprites["opponent"].x = targetXOnScreen
  @@moveAnimSprites["opponent"].y = targetYOnScreen

  #play animation
  self.pbPlayAnimation(moveID, atself = false, hitNum=0)
end #def self.showMoveAnimationOnScreen(moveID, atself = false, hitNum=0)

#=============================================================================
	# Plays a move/common animation
	#=============================================================================	
	def self.pbPlayAnimation(moveID, atself = false, hitNum=0)
		# animID = find_animation(moveID, 0, hitNum)
		animID = pbFindMoveAnimation(moveID, 0, hitNum)
		return if !animID
		anim = animID[0]
		animations = pbLoadBattleAnimations
		return if !animations
		pbAnimationCore(animations[anim], atself)
	end

	def self.pbAnimationCore(animation, atself)
		return if !animation
		@briefMessage = false
		#userSprite   = @sprites["pokemonsprite#{@currentPosition}"]
    userSprite   = @@moveAnimSprites["pkmn"]
		targetSprite = atself ? userSprite : @@moveAnimSprites["opponent"]
		# Remember the original positions of Pokémon sprites
				oldUserX = userSprite.x
				oldUserY = userSprite.y
				oldTargetX = atself ? oldUserX : targetSprite.x
				oldTargetY = atself ? oldUserY : targetSprite.y
				oldUserOx = userSprite.ox
				oldUserOy = userSprite.oy
				oldTargetOx = atself ? oldUserOx : targetSprite.ox
				oldTargetOy = atself ? oldUserOy : targetSprite.oy
		# Create the animation player
		#animPlayer = AnimationPlayerXContest.new(animation, userSprite, targetSprite, @viewport, self)
    animPlayer = AnimationPlayerXContest.new(animation, userSprite, targetSprite, @moveAnimViewport, self)
		#animPlayer = PBAnimationPlayerX.new(animation, user, target, self, oppMove)
		# Apply a transformation to the animation based on where the user and target
		# actually are. Get the centres of each sprite.
		userHeight = (userSprite&.bitmap && !userSprite.bitmap.disposed?) ? userSprite.bitmap.height : 128
		if targetSprite
		  targetHeight = (targetSprite.bitmap && !targetSprite.bitmap.disposed?) ? targetSprite.bitmap.height : 128
		else
		  targetHeight = userHeight
		end
		animPlayer.setLineTransform(
		  Battle::Scene::FOCUSUSER_X, Battle::Scene::FOCUSUSER_Y, Battle::Scene::FOCUSTARGET_X, Battle::Scene::FOCUSTARGET_Y,
			# ContestSettings::FOCUSUSER_X, ContestSettings::FOCUSUSER_Y, ContestSettings::FOCUSTARGET_X, ContestSettings::FOCUSTARGET_Y,
		  oldUserX, oldUserY - (userHeight / 2) + 80, oldTargetX, oldTargetY - (targetHeight / 2) + 80
		)
		# Play the animation
		animPlayer.start
		loop do
		  animPlayer.update
		  Graphics.update
      pbUpdateSpriteHash(@@moveAnimSprites)
		  Input.update
		  break if animPlayer.animDone?
		end
		animPlayer.dispose
		# Return Pokémon sprites to their original positions
		if userSprite
		  userSprite.x = oldUserX
		  userSprite.y = oldUserY
		  userSprite.ox = oldUserOx
		  userSprite.oy = oldUserOy
		end
		if targetSprite
		  targetSprite.x = oldTargetX
		  targetSprite.y = oldTargetY
		  targetSprite.ox = oldTargetOx
		  targetSprite.oy = oldTargetOy
		end
	end
		
	#copied directly from Scene_PlayAnimaitons
	# Returns the animation ID to use for a given move/user. Returns nil if that
	# move has no animations defined for it.
	def self.pbFindMoveAnimDetails(move2anim, moveID, idxUser, hitNum = 0)
		real_move_id = GameData::Move.get(moveID).id
		noFlip = false
		if (idxUser & 1) == 0   # On player's side
		  anim = move2anim[0][real_move_id]
		else                # On opposing side
		  anim = move2anim[1][real_move_id]
		  noFlip = true if anim
		  anim = move2anim[0][real_move_id] if !anim
		end
		return [anim + hitNum, noFlip] if anim
		return nil
	end

	# Returns the animation ID to use for a given move. If the move has no
	# animations, tries to use a default move animation depending on the move's
	# type. If that default move animation doesn't exist, trues to use Tackle's
	# move animation. Returns nil if it can't find any of these animations to use.
	def self.pbFindMoveAnimation(moveID, idxUser, hitNum)
		begin
		  move2anim = pbLoadMoveToAnim
		  # Find actual animation requested (an opponent using the animation first
		  # looks for an OppMove version then a Move version)
		  anim = pbFindMoveAnimDetails(move2anim, moveID, idxUser, hitNum)
		  return anim if anim
		  # Actual animation not found, get the default animation for the move's type
		  moveData = GameData::Move.get(moveID)
		  target_data = GameData::Target.get(moveData.target)
		  moveType = moveData.type
		  moveKind = moveData.category
		  moveKind += 3 if target_data.num_targets > 1 || target_data.affects_foe_side
		  moveKind += 3 if moveKind == 2 && target_data.num_targets > 0
		  # [one target physical, one target special, user status,
		  #  multiple targets physical, multiple targets special, non-user status]
		  typeDefaultAnim = {
			:NORMAL   => [:TACKLE,       :SONICBOOM,    :DEFENSECURL, :EXPLOSION,  :SWIFT,        :TAILWHIP],
			:FIGHTING => [:MACHPUNCH,    :AURASPHERE,   :DETECT,      nil,         nil,           nil],
			:FLYING   => [:WINGATTACK,   :GUST,         :ROOST,       nil,         :AIRCUTTER,    :FEATHERDANCE],
			:POISON   => [:POISONSTING,  :SLUDGE,       :ACIDARMOR,   nil,         :ACID,         :POISONPOWDER],
			:GROUND   => [:SANDTOMB,     :MUDSLAP,      nil,          :EARTHQUAKE, :EARTHPOWER,   :MUDSPORT],
			:ROCK     => [:ROCKTHROW,    :POWERGEM,     :ROCKPOLISH,  :ROCKSLIDE,  nil,           :SANDSTORM],
			:BUG      => [:TWINEEDLE,    :BUGBUZZ,      :QUIVERDANCE, nil,         :STRUGGLEBUG,  :STRINGSHOT],
			:GHOST    => [:LICK,         :SHADOWBALL,   :GRUDGE,      nil,         nil,           :CONFUSERAY],
			:STEEL    => [:IRONHEAD,     :MIRRORSHOT,   :IRONDEFENSE, nil,         nil,           :METALSOUND],
			:FIRE     => [:FIREPUNCH,    :EMBER,        :SUNNYDAY,    nil,         :INCINERATE,   :WILLOWISP],
			:WATER    => [:CRABHAMMER,   :WATERGUN,     :AQUARING,    nil,         :SURF,         :WATERSPORT],
			:GRASS    => [:VINEWHIP,     :MEGADRAIN,    :COTTONGUARD, :RAZORLEAF,  nil,           :SPORE],
			:ELECTRIC => [:THUNDERPUNCH, :THUNDERSHOCK, :CHARGE,      nil,         :DISCHARGE,    :THUNDERWAVE],
			:PSYCHIC  => [:ZENHEADBUTT,  :CONFUSION,    :CALMMIND,    nil,         :SYNCHRONOISE, :MIRACLEEYE],
			:ICE      => [:ICEPUNCH,     :ICEBEAM,      :MIST,        nil,         :POWDERSNOW,   :HAIL],
			:DRAGON   => [:DRAGONCLAW,   :DRAGONRAGE,   :DRAGONDANCE, nil,         :TWISTER,      nil],
			:DARK     => [:PURSUIT,      :DARKPULSE,    :HONECLAWS,   nil,         :SNARL,        :EMBARGO],
			:FAIRY    => [:TACKLE,       :FAIRYWIND,    :MOONLIGHT,   nil,         :SWIFT,        :SWEETKISS]
		  }
		  if typeDefaultAnim[moveType]
			anims = typeDefaultAnim[moveType]
			if GameData::Move.exists?(anims[moveKind])
			  anim = pbFindMoveAnimDetails(move2anim, anims[moveKind], idxUser)
			end
			if !anim && moveKind >= 3 && GameData::Move.exists?(anims[moveKind - 3])
			  anim = pbFindMoveAnimDetails(move2anim, anims[moveKind - 3], idxUser)
			end
			if !anim && GameData::Move.exists?(anims[2])
			  anim = pbFindMoveAnimDetails(move2anim, anims[2], idxUser)
			end
		  end
		  return anim if anim
		  # Default animation for the move's type not found, use Tackle's animation
		  if GameData::Move.exists?(:TACKLE)
			return pbFindMoveAnimDetails(move2anim, :TACKLE, idxUser)
		  end
		rescue
		end
		return nil
	end

#=============================================================================
# Check for CR demo
#=============================================================================	
def self.pbCheckCRRewards
  if $game_variables[140] != true
    #if the player met requirements in their save file of the CR demo
    print "cr demo switch 60: #{pbSingleSaveTest("Crustang Racing Demo","Switch",60)}"
    print "cr demo switch 61: #{pbSingleSaveTest("Crustang Racing Demo","Switch",61)}"
    if pbSingleSaveTest("Crustang Racing Demo","Switch",60) && pbSingleSaveTest("Crustang Racing Demo","Switch",61)
      print "player has played 5+ races and exported settings"
      $game_variables[140] = true
    elsif pbSingleSaveTest("Crustang Racing Demo","Exist") #save file exists
      print "save file exists"
      $game_variables[140] = true
    else
      #no rewards to give
      print "no rewards to give"
    end
  end
end #def pbCheckCRRewards

#=============================================================================
# Following Pkmn EX Changes
#=============================================================================
#from github issue 1495
#https://github.com/untamed-team/project-untamed/issues/1495
#do a prompt so when you're toggling through the follower mons, if you end up on a big boi, you get the "time and place" error like if you try to bike inside, or SKy's suggestion
#"This area doesn't provide enough space for your Titanotrop.
#Your Titanotrop returned to its Pokéball."

FOLLOWING_PKMN_INDOOR_HEIGHT_EXCEPTIONS =  [
 #:MUDSMACHE this is an example
  :TARTUSK,
  :PEROXOTAL,
  :ELLTAR,
  :MALHARO,
  :SPECTERZAL,
  :DUNSENDED,
  :GYARADOS,
  :BATHYGIGAS
]
$didmsgonce = false

EventHandlers.add(:following_pkmn_appear, :height, proc { |pkmn|
  metadata = $game_map.metadata
  if metadata && metadata.outdoor_map != true
    # Don't follow if the Pokemon's height is greater than 3 meters and there are no encounters ie a building or something
    height =  GameData::Species.get_species_form(pkmn.species, pkmn.form).height
    if (height / 10.0) > 3.0 && !$PokemonEncounters.encounter_possible_here? && !FOLLOWING_PKMN_INDOOR_HEIGHT_EXCEPTIONS.include?(pkmn.species)
      case pkmn.gender
      when 0
        genderText = "He"
      when 1
        genderText = "She"
      when 2
        genderText = "It"
      end
      unless $didmsgonce
        $didmsgonce=true
        pbMessage(_INTL("There's not enough space here for #{pkmn.name}...\n#{genderText} returned to the ball."))
      end
      next false
    end
    next false if $PokemonEncounters.nil? #added by Gardenette to prevent a crash
  end
})

#############################################
# Create a text file #
#############################################
# Example function to create a text file from a string
def self.pbCreateTextFile(filename, content, writeType="w")
  begin
    File.open(filename, writeType, encoding: "UTF-8") do |file|
      file.write(content)
    end
    # The file has been successfully created.
    return true
  rescue
    # An error occurred.
    return false
  end
end

end #class GardenUtil

#############################################
# Adding a "mirror" method for Bitmap class #
#############################################
class Bitmap
  def mirror
    new_bitmap = Bitmap.new(self.width, self.height)
    for y in 0...self.height
      for x in 0...self.width
        # Get the pixel from the original bitmap
        pixel = self.get_pixel(x, y)
        # Put the pixel in the mirrored position on the new bitmap
        new_bitmap.set_pixel(self.width - 1 - x, y, pixel)
      end
    end
    return new_bitmap
  end
end

#############################################
# Default Trainer Name if One isn't Entered #
#############################################
def pbSuggestTrainerName(gender)
  userName = "Ayylmao"
  userName = "Homero" if gender == 0 # guy
  userName = "Peppa" if gender == 1 # gal
  return userName
end

#############################################
# Crustang Riding #
#############################################
#Pulled from Overworld Bug Fixes
#For modifying the bike character set
class Game_Player < Game_Character
  def pbGetPlayerCharset(charset, trainer = nil, force = false)
    trainer = $player if !trainer
    outfit = (trainer) ? trainer.outfit : 0
  
    # --- CRUSTANG MODIFICATION START ---
    # Check if we are currently looking for the cycle charset
    meta = GameData::PlayerMetadata.get(trainer&.character_ID || 1)
    is_cycling = (charset == meta.cycle_charset)
  
    # We bypass the cache check if cycling, so it can detect party changes immediately
    if !is_cycling
      return nil if !force && $game_player&.charsetData &&
                  $game_player.charsetData[0] == trainer.character_ID &&
                  $game_player.charsetData[1] == charset &&
                  $game_player.charsetData[2] == outfit
    end
  
    $game_player.charsetData = [trainer.character_ID, charset, outfit] if $game_player
  
    ret = charset
  
    # Logic for Crustang overrides
    if is_cycling
      target = trainer.party.find { |p| !p.egg? && p.species == :CRUSTANG }
      if target
        colors = ["classic", "orange", "yellow", "green", "blue", "indigo", "purple", "pink", "black", "white"]
        c_color = colors[target.form] || "classic"
        c_shiny = target.shiny? ? "s" : "n"
        path = "Crustang Riding/#{trainer.gender}_#{c_color}_#{c_shiny}"
      
        # Verify the file exists before returning it, otherwise use the bike
        if pbResolveBitmap("Graphics/Characters/" + path)
          return path
        end
      end
    end
    # --- CRUSTANG MODIFICATION END ---

    # Original outfit logic
    if pbResolveBitmap("Graphics/Characters/" + ret + "_" + outfit.to_s)
      ret = ret + "_" + outfit.to_s
    end
    return ret
  end

  def set_movement_type(type)
    meta = GameData::PlayerMetadata.get($player&.character_ID || 1)
    new_charset = nil
    case type
    when :fishing
      new_charset = pbGetPlayerCharset(meta.fish_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    when :surf_fishing
      new_charset = pbGetPlayerCharset(meta.surf_fish_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    when :diving, :diving_fast, :diving_jumping, :diving_stopped
      self.move_speed = 3 if !@move_route_forcing
      new_charset = pbGetPlayerCharset(meta.dive_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    when :surfing, :surfing_fast, :surfing_jumping, :surfing_stopped
      if !@move_route_forcing
        self.move_speed = (type == :surfing_jumping) ? 3 : 4
      end
      new_charset = pbGetPlayerCharset(meta.surf_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    
    when :cycling, :cycling_fast, :cycling_jumping, :cycling_stopped
      if !@move_route_forcing
        self.move_speed = (type == :cycling_jumping) ? 3 : 5
      end
      
      # Shadow Logic Integration
      if $player.party.any? { |p| !p.egg? && p.species == :CRUSTANG }
        pbSetOverworldShadow("bigShadow")
      else
        pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
      end
      
      # Fetches Crustang string from the helper above
      new_charset = pbGetPlayerCharset(meta.cycle_charset, nil, true)

    when :running
      self.move_speed = 4 if !@move_route_forcing
      new_charset = pbGetPlayerCharset(meta.run_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    when :ice_sliding
      self.move_speed = 4 if !@move_route_forcing
      new_charset = pbGetPlayerCharset(meta.walk_charset)
      # Ensure shadow returns to normal
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
    else   # :walking, :jumping, :walking_stopped
      self.move_speed = 3 if !@move_route_forcing
      # Ensure shadow returns to normal when walking
      pbSetOverworldShadow(OWShadowSettings::PLAYER_SHADOW_FILENAME)
      new_charset = pbGetPlayerCharset(meta.walk_charset)
    end
    
    @character_name = new_charset if new_charset
    #$game_player&.refresh_charset #commented out as it overrides the run sprite for some reason (and possibly others that haven't been tested). This doesn't seem to be needed to work
  end
end

#For modifying the music that plays on the bike
#def pbMountBike
#  return if $PokemonGlobal.bicycle
#  $PokemonGlobal.bicycle = true
#  $stats.cycle_count += 1
#  pbUpdateVehicle
#  bike_bgm = GameData::Metadata.get.bicycle_BGM
#  pbCueBGM(bike_bgm, 0.5) if bike_bgm
#  pbPokeRadarCancel
#end

#-----------------------------------------------------------------------------
# * Furfrou Trims
#-----------------------------------------------------------------------------
FURFROU_TRIM_COST = 500
TRIM_RULES = {
  0 => proc { true },
  1 => proc { true }, #$game_switches[999]
  2 => proc { true }, #$game_variables[99] >= 1
  3 => proc { true }, #$player.badge_count >= 1
  4 => proc { true },
  5 => proc { true },
  6 => proc { true },
  7 => proc { true },
  8 => proc { false },
  9 => proc { true }
}
TRIM_NAMES = {
  0 => _INTL("Natural Trim"),
  1 => _INTL("Heart Trim"),
  2 => _INTL("Star Trim"),
  3 => _INTL("Diamond Trim"),
  4 => _INTL("Debutante Trim"),
  5 => _INTL("Matron Trim"),
  6 => _INTL("Dandy Trim"),
  7 => _INTL("La Reine Trim"),
  8 => _INTL("Kabuki Trim"),
  9 => _INTL("Pharaoh Trim")
}

def furfrouTrimsNPC
  $game_variables[36] = 0
  pbMessage(_INTL("Which lovely Furfrou shall I trim?"))
  pbChooseTradablePokemon(36, 37, proc { |pkmn| pkmn.isSpecies?(:FURFROU) })
  pkmn = $player.party[$game_variables[36]]
  if $game_variables[36] == -1
    pbMessage(_INTL("Changed your mind? That's fine, Dear, don't worry."))
    return
  else
    availableForms = []
    TRIM_NAMES.keys.each do |f| 
      next unless TRIM_RULES[f] && TRIM_RULES[f].call
      availableForms.push([f, TRIM_NAMES[f]])
    end
    if availableForms.empty?
      echoln("trim bugz regarding availableForms")
      pbMessage(_INTL("It seems no trims are available right now."))
      return
    else
      choices = []
      availableForms.each do |formName|
        choices.push(_INTL("#{formName[1]}"))
      end
      choices.push(_INTL("Nevermind"))
    end
    
    loop do
      new_form = pbMessage(_INTL("Which trim would you like?"), choices, choices.length)
      if new_form == -1 || new_form == choices.length-1
        pbMessage(_INTL("Changed your mind? That's fine, Dear, don't worry."))
        break
      end
      new_form = availableForms[new_form][0]
      
      #the selection matches current trim
      if new_form == pkmn.form
        pbMessage(_INTL("Your #{pkmn.name} already has that trim, Dear."))
        next #loop back to trim choices
      end

      shinyPath = pkmn.shiny? ? "Shiny/" : ""
      filePath = "Furfrou Trims/#{shinyPath}FURFROU_#{new_form}"
      #pbMessage(_INTL("\\f[#{filePath}]This is what #{pkmn.name} will look like. Is that fine?"))
      decision = pbConfirmMessage(_INTL("\\f[#{filePath}]This is what #{pkmn.name} will look like. Is that fine?"))
      
      if decision == false
        next #loop back to trim choices
      end

      #subtract money
      $player.money -= FURFROU_TRIM_COST
      pbSEPlay("Mart buy item")
      pbWait(20)
      pbSEPlay("Trim")
      pbWait(100)
      
      #change form
      pkmn.form = new_form
      FollowingPkmn.refresh
      pbMessage(_INTL("\\me[Contests_Get Accessory]#{pkmn.name} now has the \\c[1]#{pkmn.species_data.form_name.to_s}\\c[0]!"))
      pbWait(20)
      break
    end #loop do
  end #if $game_variables[36] == -1
  
end #def furfrouTrimsNPC

#===============================================================================
# Mystery Gift system
# By Maruno, edited by Gardenette
#===============================================================================
# This url is the location of an example Mystery Gift file.
# You should change it to your file's url once you upload it.
#===============================================================================
module MysteryGift
  #my pastebin account has a paste (which never expires) for the mystery gifts
  URL = "https://pastebin.com/raw/VUvfZYiq"
end

def pbReceivedGiftInAnySaveFile?(gift)
  #iterate through other valid save files and set the mystery gifts array to be the same value as this save file's mystery gift array
  Console.echo_warn "checking all save files for #{gift}"
  SaveData.each_slot do |file_slot|
    saveFileName = file_slot
	  full_path = SaveData.get_full_path(file_slot)
	  next if !File.file?(full_path)
	  temp_save_data = SaveData.read_from_file(full_path)
    saveFileMysteryGifts = temp_save_data[:player].mystery_gifts
    saveFileMysteryGifts.each do |elementInMysteryGiftArray|
      Console.echo_warn "Checking '#{saveFileName}' because it has mystery gifts received"
      if elementInMysteryGiftArray[0] == gift[0]
        Console.echo_warn "#{gift} received on checked save file '#{saveFileName}'"
        Console.echo_warn "returning true"
        return true
      else
        Console.echo_warn "#{gift} not received on checked save file '#{saveFileName}'"
      end #if saveFileMysteryGifts[elementInMysteryGiftArray][0] == gift[0]
    end #saveFileMysteryGifts.each do |mysteryGiftArray|
	end #SaveData.each_slot do |file_slot|
  Console.echo_warn "returning false since #{gift} was not received on any checked save file"
  return false #return false if we didn't find the gift on any save file
end #def pbReceivedGiftInOtherSaveFile

def pbEligibleToReceiveGift?(gift)
  giftID = gift[0]
  if giftID == 1 #check for shiny crabrawler, gift ID 1
    #check for Crustang Racing Demo save file
    crustangRacingDemoRequirementsFulfilled = false
    #crustangRacingDemoRequirementsFulfilled = (pbSaveTest("Crustang Racing Demo","switch",60) && pbSaveTest("Crustang Racing Demo","switch",61))
    save_path = "#{ENV['APPDATA']}/Crustang Racing Demo/Game.rxdata"
		if File.exists?(save_path)
      #the demo exists
      temp_save_data = SaveData.read_from_file(save_path)
      #now check if the correct switches are on (60 and 61) and map last saved on was 1 or 2 (only possible ones for CR demo)
      crustangRacingDemoRequirementsFulfilled = true if temp_save_data[:switches][60] && temp_save_data[:switches][61] && (temp_save_data[:map_factory].map.map_id == 1 || temp_save_data[:map_factory].map.map_id == 2)
    end
    return crustangRacingDemoRequirementsFulfilled
  elsif giftID == 3 #check for e floette, gift ID 3
    #check all incompatible save files for demo 1 save with certain switch turned on
    demo1RequirementsFulfillded = false
    location = File.join(ENV['APPDATA'],"project-untamed/Incompatiable Save Files")
    Dir.each_child(location) do |filename|
      next if File.extname(filename) != ".rxdata"
	    file_path = File.join(location, filename)
	    temp_save_data = SaveData.get_data_from_file(file_path)
      demo1RequirementsFulfillded = true if temp_save_data[:variables][Settings::DEMO_NUMBER_VARIABLE] <= 1 && temp_save_data[:player].pokedex.owned_count >= 65
      
		end #Dir.each_child(location) do |filename|
    return demo1RequirementsFulfillded
  else
    #this is any other gift and has no restrictions
    return true
  end
end #def pbEligibleToReceiveGift?

#===============================================================================
# Downloads all available Mystery Gifts that haven't been downloaded yet.
#===============================================================================
# Called from the Continue/New Game screen.
def pbDownloadMysteryGift(trainer)
  sprites = {}
  viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
  viewport.z = 99999
  addBackgroundPlane(sprites, "background", "mysteryGiftbg", viewport)
  pbFadeInAndShow(sprites)
  sprites["msgwindow"] = pbCreateMessageWindow
  pbMessageDisplay(sprites["msgwindow"], _INTL("You can receive each gift on \\c[2]only one save file\\c[0], and the game will save, so choose wisely which save file you receive it on!"))
  pbMessageDisplay(sprites["msgwindow"], _INTL("Searching for a gift.\nPlease wait...\\wtnp[0]"))
  string = pbDownloadToString(MysteryGift::URL)
  if nil_or_empty?(string)
    pbMessageDisplay(sprites["msgwindow"], _INTL("No new gifts are available."))
  else
    online = pbMysteryGiftDecrypt(string)
    pending = []
    online.each do |gift|
      notgot = true
      notgot = false if pbReceivedGiftInAnySaveFile?(gift)
      notgot = false if !pbEligibleToReceiveGift?(gift)
      #trainer.mystery_gifts.each do |j|
      #  notgot = false if j[0] == gift[0] #this is only checking the current save file
      #end #trainer.mystery_gifts.each do |j|
      pending.push(gift) if notgot
    end
    if pending.length == 0
      pbMessageDisplay(sprites["msgwindow"], _INTL("No new gifts are available."))
    else
      loop do
        commands = []
        pending.each do |gift|
          commands.push(gift[3])
        end
        commands.push(_INTL("Cancel"))
        pbMessageDisplay(sprites["msgwindow"], _INTL("Choose the gift you want to receive.\\wtnp[0]"))        
        command = pbShowCommands(sprites["msgwindow"], commands, -1)
        if command == -1 || command == commands.length - 1
          break
        else
          gift = pending[command]
          sprites["msgwindow"].visible = false
          if gift[1] == 0
            sprite = PokemonSprite.new(viewport)
            sprite.setOffset(PictureOrigin::CENTER)
            sprite.setPokemonBitmap(gift[2])
            sprite.x = Graphics.width / 2
            sprite.y = -sprite.bitmap.height / 2
          else
            sprite = ItemIconSprite.new(0, 0, gift[2], viewport)
            sprite.x = Graphics.width / 2
            sprite.y = -sprite.height / 2
          end
          distanceDiff = 8 * 20 / Graphics.frame_rate
          loop do
            Graphics.update
            Input.update
            sprite.update
            sprite.y += distanceDiff
            break if sprite.y >= Graphics.height / 2
          end
          #pbMEPlay("Battle capture success")
          #added by Gardenette
          trainer.mystery_gifts.push(gift)
          pending.delete_at(command)
          pbReceiveMysteryGift(gift[0])

          #(Graphics.frame_rate * 3).times do
          #  Graphics.update
          #  Input.update
          #  sprite.update
          #  pbUpdateSceneMap
          #end
          
          #pbMessageDisplay(sprites["msgwindow"], _INTL("The gift has been received!")) { sprite.update }
          #pbMessageDisplay(sprites["msgwindow"], _INTL("Please pick up your gift from the deliveryman in any Poké Mart.")) { sprite.update }
          
          
          opacityDiff = 16 * 20 / Graphics.frame_rate
          loop do
            Graphics.update
            Input.update
            sprite.update
            sprite.opacity -= opacityDiff
            break if sprite.opacity <= 0
          end
          sprite.dispose
        end
        sprites["msgwindow"].visible = true

        #added by Gardenette
        Game.save
        pbMessage(_INTL("\\wtnp[1]Saving game...\\wtnp[0]"))
        (Graphics.frame_rate * 1).times do
          Graphics.update
          pbUpdateSceneMap
        end
        
        if pending.length == 0
          pbMessageDisplay(sprites["msgwindow"], _INTL("No new gifts are available."))
          break
        end
      end
    end
  end
  pbFadeOutAndHide(sprites)
  pbDisposeMessageWindow(sprites["msgwindow"])
  pbDisposeSpriteHash(sprites)
  viewport.dispose
end

def pbReceiveMysteryGift(id)
  index = -1
  $player.mystery_gifts.length.times do |i|
    if $player.mystery_gifts[i][0] == id && $player.mystery_gifts[i].length > 1
      index = i
      break
    end
  end
  if index == -1
    pbMessage(_INTL("Couldn't find an unclaimed Mystery Gift with ID {1}.", id))
    return false
  end
  gift = $player.mystery_gifts[index]
  if gift[1] == 0   # Pokémon
    gift[2].personalID = rand(2**16) | (rand(2**16) << 16)
    gift[2].calc_stats
    time = pbGetTimeNow
    gift[2].timeReceived = time.getgm.to_i
    gift[2].obtain_method = 4   # Fateful encounter
    gift[2].record_first_moves
    gift[2].obtain_level = gift[2].level
    gift[2].obtain_map = $game_map&.map_id || 0
    was_owned = $player.owned?(gift[2].species)
    if pbAddPokemonSilent(gift[2])
      pbMessage(_INTL("\\me[Pkmn get]{1} received {2}!\\wtnp[60]", $player.name, gift[2].name))
      $player.mystery_gifts[index] = [id]
      # Show Pokédex entry for new species if it hasn't been owned before
      if Settings::SHOW_NEW_SPECIES_POKEDEX_ENTRY_MORE_OFTEN && !was_owned && $player.has_pokedex
        pbMessage(_INTL("{1}'s data was added to the Pokédex.", gift[2].name))
        $player.pokedex.register_last_seen(gift[2])
        pbFadeOutIn {
          scene = PokemonPokedexInfo_Scene.new
          screen = PokemonPokedexInfoScreen.new(scene)
          screen.pbDexEntry(gift[2].species)
        }
      end
      return true
    end
  elsif gift[1] > 0   # Item
    item = gift[2]
    qty = gift[1]
    if $bag.can_add?(item, qty)
      $bag.add(item, qty)
      itm = GameData::Item.get(item)
      itemname = (qty > 1) ? itm.name_plural : itm.name
      if item == :LEFTOVERS
        pbMessage(_INTL("\\me[Item get]You obtained some \\c[1]{1}\\c[0]!\\wtnp[30]", itemname))
      elsif itm.is_machine?   # TM or HM
        pbMessage(_INTL("\\me[Item get]You obtained \\c[1]{1} {2}\\c[0]!\\wtnp[30]", itemname,
                        GameData::Move.get(itm.move).name))
      elsif qty > 1
        pbMessage(_INTL("\\me[Item get]You obtained {1} \\c[1]{2}\\c[0]!\\wtnp[30]", qty, itemname))
      elsif itemname.starts_with_vowel?
        pbMessage(_INTL("\\me[Item get]You obtained an \\c[1]{1}\\c[0]!\\wtnp[30]", itemname))
      else
        pbMessage(_INTL("\\me[Item get]You obtained a \\c[1]{1}\\c[0]!\\wtnp[30]", itemname))
      end
      $player.mystery_gifts[index] = [id]
      return true
    end
  end
  return false
end

#===============================================================================
# Update method for Spriteset_Map now changes tone of panoramas to match day/night tones
#===============================================================================
class Spriteset_Map
  def update
    if @panorama_name != @map.panorama_name || @panorama_hue != @map.panorama_hue
      @panorama_name = @map.panorama_name
      @panorama_hue  = @map.panorama_hue
      @panorama.set_panorama(nil) if !@panorama.bitmap.nil?
      @panorama.set_panorama(@panorama_name, @panorama_hue) if !nil_or_empty?(@panorama_name)
      Graphics.frame_reset
    end
    if @fog_name != @map.fog_name || @fog_hue != @map.fog_hue
      @fog_name = @map.fog_name
      @fog_hue = @map.fog_hue
      @fog.set_fog(nil) if !@fog.bitmap.nil?
      @fog.set_fog(@fog_name, @fog_hue) if !nil_or_empty?(@fog_name)
      Graphics.frame_reset
    end
    tmox = (@map.display_x / Game_Map::X_SUBPIXELS).round
    tmoy = (@map.display_y / Game_Map::Y_SUBPIXELS).round
    @@viewport1.rect.set(0, 0, Graphics.width, Graphics.height)
    @@viewport1.ox = 0
    @@viewport1.oy = 0
    @@viewport1.ox += $game_screen.shake
    @panorama.ox = tmox / 2
    @panorama.oy = tmoy / 2
    @fog.ox         = tmox + @map.fog_ox
    @fog.oy         = tmoy + @map.fog_oy
    @fog.zoom_x     = @map.fog_zoom / 100.0
    @fog.zoom_y     = @map.fog_zoom / 100.0
    @fog.opacity    = @map.fog_opacity
    @fog.blend_type = @map.fog_blend_type
    @fog.tone       = @map.fog_tone
    @panorama.update
    @fog.update
    @character_sprites.each do |sprite|
      sprite.update
    end
    if self.map == $game_map
      @weather.fade_in($game_screen.weather_type, $game_screen.weather_max, $game_screen.weather_duration)
    else
      @weather.fade_in(:None, 0, 20)
    end
    @weather.ox   = tmox
    @weather.oy   = tmoy
    @weather.update
    @@viewport1.tone = $game_screen.tone
    
    if @panorama
      t = PBDayNight.getTone
      @panorama.color = Color.new(t.red, t.green, t.blue, t.gray)
    end

    @@viewport3.color = $game_screen.flash_color
    @@viewport1.update
    @@viewport3.update

    @@viewport3.tone.set(0, 0, 0, 0)
    _animationSprite_update
    @usersprites.each { |sprite| sprite.update if !sprite.disposed? }
  end
end

#===============================================================================
# Method for picking berries - give cultivars of banned berries when picking
#===============================================================================
#this comes from Overworld_berryPlants.rb
#for other instances of pbPickBerry, check Item Description.rb and BerryPots.rb
def pbPickBerry(berry, qty = 1)
  #if banned berry, replace berry with cultivar counterpart
  cultivar = "#{berry.to_s}_C"
  if !GameData::Item.get(cultivar).nil?
    berry = GameData::Item.get(cultivar)
  else
    berry = GameData::Item.get(berry)
  end

  berry_name = (qty > 1) ? berry.name_plural : berry.name
  if qty > 1
    message = _INTL("There are {1} \\c[1]{2}\\c[0]!\nWant to pick them?", qty, berry_name)
  else
    message = _INTL("There is 1 \\c[1]{1}\\c[0]!\nWant to pick it?", berry_name)
  end
  return false if !pbConfirmMessage(message)
  if !$bag.can_add?(berry, qty)
    pbMessage(_INTL("Too bad...\nThe Bag is full..."))
    return false
  end
  $stats.berry_plants_picked += 1
  if qty >= GameData::BerryPlant.get(berry.id).maximum_yield
    $stats.max_yield_berry_plants += 1
  end
  $bag.add(berry, qty)
  if qty > 1
    pbMessage(_INTL("\\me[Berry get]You picked the {1} \\c[1]{2}\\c[0].\\wtnp[30]", qty, berry_name))
  else
    pbMessage(_INTL("\\me[Berry get]You picked the \\c[1]{1}\\c[0].\\wtnp[30]", berry_name))
  end
  pocket = berry.pocket
  pbMessage(_INTL("{1} put the \\c[1]{2}\\c[0] in the <icon=bagPocket{3}>\\c[1]{4}\\c[0] Pocket.\1",
                  $player.name, berry_name, pocket, PokemonBag.pocket_names[pocket - 1]))
  if Settings::NEW_BERRY_PLANTS
    pbMessage(_INTL("The soil returned to its soft and earthy state."))
  else
    pbMessage(_INTL("The soil returned to its soft and loamy state."))
  end
  this_event = pbMapInterpreter.get_self
  pbSetSelfSwitch(this_event.id, "A", true)
  return true
end

#===============================================================================
# Add a watering can for Mazah
#===============================================================================
module GameData
  class BerryPlant
    WATERING_CANS                = [:SPRAYDUCK, :SQUIRTBOTTLE, :WAILMERPAIL, :SPRINKLOTAD, :WATERINGCAN]
  end #class BerryPlant
end #module GameData

#===============================================================================
# BGM Fading - Add Fade-in
#===============================================================================
#usage: pbFadeInBGM("Route 1", 100, 100, 10)
def pbFadeInBGM(bgm_name, target_volume = nil, pitch = nil, timeInSeconds = 0.0)
  return if !bgm_name
  #start playing the file immediately at volume 0
  pbBGMPlay(bgm_name, 0, pitch)
  
  start_volume = 0
  total_frames = timeInSeconds * Graphics.frame_rate
  #Console.echo_warn "target_volume is #{target_volume}, and total_frames is #{total_frames}"
  increment = (target_volume - start_volume) / total_frames.to_f
  #Console.echo_warn "increment is #{increment}"
  current_volume = start_volume
  frame_count = 0

  #register a non-blocking frame handler
  EventHandlers.add(:on_frame_update, :audio_fade_in, proc {
    #Console.echo_warn "frame_count is #{frame_count}"
    #Console.echo_warn "current_volume is #{current_volume}"
    frame_count += 1
    current_volume += increment

    #set updated volume
    pbBGMPlay(bgm_name, current_volume.clamp(0, 100).round, pitch)
    #Audio.bgm_set_volume(current_volume.clamp(0, 100).round)

    #clean up and remove handler when completed
    if frame_count >= total_frames
      EventHandlers.remove(:on_frame_update, :audio_fade_in)
    end #if frame_count >= total_frames
  }) #EventHanlders.add
end #def pbBGMPlayFadeIn

#===============================================================================
# Custom Self-switches
#===============================================================================
#E is reserved for reducing lag on large maps
#usage: s:self_switch("E")
def self_switch(letter)
  return $game_self_switches[[@map_id, @id, letter]]
end

#===============================================================================
# Reduce Lag on Maps - Like Calojarro Exterior
#===============================================================================
#Add the ID of a map you want to cull (reduce lag) to the array MAPS_THAT_NEED_CULLING

TILE_DISTANCE_FROM_PLAYER_TOLERANCE = 20
MAPS_THAT_NEED_CULLING = [
  96, #Calojarro Exterior
  26, #Route 2
]

#hijacked the update method that causes lag on maps with lots of events: 003_Sprite_Character
class Sprite_Character < RPG::Sprite
  alias culling_sprite_update update
  def update
    return if @character.is_a?(Game_Event) && !@character.should_update?

    #should we skip updating?
    #skip updating if current map is one that needs culling, if event (@character) name doesn't contain "eflr", and if @character is far from the player (not within TILE_DISTANCE_FROM_PLAYER_TOLERANCE)
    if @character != $game_player
      #calculate event's distance from player
      outOfDistance = ($game_player.x - @character.x).abs > TILE_DISTANCE_FROM_PLAYER_TOLERANCE || ($game_player.y - @character.y).abs > TILE_DISTANCE_FROM_PLAYER_TOLERANCE
      
      if MAPS_THAT_NEED_CULLING.include?($game_map.map_id) && !@character.name[/eflr/] && outOfDistance
        #Console.echo_warn "map needs culling" if MAPS_THAT_NEED_CULLING.include?($game_map.map_id)
        #Console.echo_warn "@character name does not contain 'eflr'" if !@character.name[/eflr/]
        #Console.echo_warn "@character is not within distance" if outOfDistance
        return
      end
    end

    culling_sprite_update
  end
end

#currently this breaks following pkmn's ability to pathfind

#hijacked the update method for events on the map to skip updating events when on certain maps unless player is close to the event (with some events excluded via "eflr" in their name)
class Game_Event < Game_Character
  alias culling_event_update update  
  def update
    #should we skip updating?
    #skip updating if current map is one that needs culling, if event (event) name doesn't contain "eflr", if event is far from the player (not within TILE_DISTANCE_FROM_PLAYER_TOLERANCE), and if the event isn't the following pkmn
    #calculate event's distance from player
      outOfDistance = ($game_player.x - event.x).abs > TILE_DISTANCE_FROM_PLAYER_TOLERANCE || ($game_player.y - event.y).abs > TILE_DISTANCE_FROM_PLAYER_TOLERANCE
      
      if MAPS_THAT_NEED_CULLING.include?($game_map.map_id) && !event.name[/eflr/] && outOfDistance && !event.name == "FollowingPkmn"
        #Console.echo_warn "map needs culling" if MAPS_THAT_NEED_CULLING.include?($game_map.map_id)
        #Console.echo_warn "event name does not contain 'eflr'" if !event.name[/eflr/]
        #Console.echo_warn "event is not within distance" if outOfDistance
        return
      end

    culling_event_update
  end
end

#===============================================================================
# Detect OS
#===============================================================================
def detectOS
  case RUBY_PLATFORM
  when /cygwin|mswin|mingw|bccwin|wince|emx/
    return "windows"
  when /darwin/
    return "mac"
  when /linux/
    return "linux"
  else
    return "unknown"
  end
end

#===============================================================================
# Shell Horn (Crustang Horn)
#===============================================================================
ItemHandlers::UseFromBag.add(:SHELLHORN, proc { |item|
  next (pbCanCallCrustang?) ? 2 : 0
})

ItemHandlers::UseInField.add(:SHELLHORN, proc { |item|
  if pbCanCallCrustang?
    $game_switches[158] = true
    pbSEPlay("Cries/CRUSTANG",100)
    #select fly location
    pkmn = Pokemon.new(:CRUSTANG, 5)
    move = GameData::Move.get(:FLY)
    scene = PokemonRegionMap_Scene.new(-1, false)
    screen = PokemonRegionMapScreen.new(scene)
    ret = screen.pbStartFlyScreen
    if ret
      $game_temp.fly_destination = ret
    end
    $game_switches[158] = false
    pbFastTravel(pkmn = pkmn, move = :FLY)
    next true
  end
  next false
})

def pbCanCallCrustang?(pkmn = nil, show_messages = true)
  return false if !pbCheckHiddenMoveBadge(Settings::BADGE_FOR_FLY, show_messages)
  #return false if !$DEBUG && !pkmn #&& !$player.get_pokemon_with_move(:FLY)
  if !$game_player.can_map_transfer_with_follower?
    pbMessage(_INTL("It can't be used when you have someone with you.")) if show_messages
    return false
  end
  if !$game_map.metadata&.outdoor_map
    pbMessage(_INTL("You can't use that here.")) if show_messages
    return false
  end
  return true
end

def pbFastTravel(pkmn = nil, move = :FLY)
  return false if $game_temp.fly_destination.nil?
  pkmn = $player.get_pokemon_with_move(move) if !pkmn
  if !$DEBUG && !pkmn
    $game_temp.fly_destination = nil
    yield if block_given?
    return false
  end
  if !pkmn || !pbHiddenMoveAnimation(pkmn)
    name = pkmn&.name || $player.name
    pbMessage(_INTL("{1} used {2}!", name, GameData::Move.get(move).name))
  end
  $stats.fly_count += 1
  pbFadeOutIn {
    pbSEPlay("FastTravel")
    $game_temp.player_new_map_id    = $game_temp.fly_destination[0]
    $game_temp.player_new_x         = $game_temp.fly_destination[1]
    $game_temp.player_new_y         = $game_temp.fly_destination[2]
    $game_temp.player_new_direction = 2
    $game_temp.fly_destination = nil
    $scene.transfer_player
    $game_map.autoplay
    $game_map.refresh
    yield if block_given?
    pbWait(Graphics.frame_rate / 4)
  }
  pbEraseEscapePoint
  return true
end