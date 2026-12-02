################# CSC258 Assembly Final Project ###################
# This file contains our implementation of Magical Drop.
#
# Student 1: Joshua Morton 
# Student 2: Cindy Liu 1009853400
#
# We assert that the code submitted here is entirely our own 
# creation, and will indicate otherwise when it is not.
#
######################## Bitmap Display Configuration ########################
# - Unit width in pixels: 8      
# - Unit height in pixels: 8    
# - Display width in pixels: 256  
# - Display height in pixels:  256 
# - Base Address for Display:   0x10008000 ($gp)
##############################################################################

    .data
##############################################################################
# Immutable Data
##############################################################################
# The address of the bitmap display. Don't forget to connect it!
ADDR_DSPL:
    .word 0x10008000
# The address of the keyboard. Don't forget to connect it!
ADDR_KBRD:
    .word 0xffff0000

##############################################################################
# Mutable Data
##############################################################################


PLAYER_POSITION:
    .word 3
    
BUBBLES_HELD:
    .word 0

COLOR_HELD:
    .word 0

PAUSE:
  .word 0  #checks if it has been paused or not

KEYS_PRESSED:
  .word 0 # keeps track of pressed keys.


ROW_CLOCK:
  .word 0
  
ROW_TOTAL_TIME:
  .word 200 # counts up to this nnum to advance a row

DECREASE_ADVANCE_TIME:
  .word 20 # these numbers just so that the gradually increasing speed cna be noticeable otherwise cant really tell
# 7 across, 14 down
BOARD_STATE:
    .byte 0:98




##############################################################################
# Code
##############################################################################
	.text
	.globl main	

    # Run the game.
main:
li $a0, 1
li $a1, 1
li $a2, 9
li $a3, 16
jal draw_box_outline

jal advance_row
jal advance_row

game_loop:
# 1a. Check if key has been pressed
# 1b. Check which key has been pressed
# 2a. Check for collisions
# 2b. Update locations (capsules)
    
jal keyboard_controller

la $t0, BOARD_STATE + 91 #checks if there is a bubble in the last row, ans stops 
la $t6, BOARD_STATE + 98
check_across_board:
lb $t5, 0($t0)
bne $t5, $zero, game_over
addi $t0, $t0, 1
bne $t0, $t6, check_across_board
lw $t0, PAUSE
bne $t0, $zero, sleep
lw $t0, ROW_CLOCK #basically increases everyloop
addi $t0, $t0, 1
sw $t0, ROW_CLOCK
lw $t1, ROW_TOTAL_TIME # check if less than the time interval
bne $t0, $t1, done_timer
sw $zero, ROW_CLOCK
jal advance_row

lw $t0, ROW_TOTAL_TIME
li $t1, 60
blt $t0, $t1, done_timer
lw $t1, DECREASE_ADVANCE_TIME

sub $t0, $t0, $t1
sw $t0, ROW_TOTAL_TIME

done_timer:
li $a0, 1
li $a1, 1
li $a2, 9
li $a3, 16
jal draw_box_outline

# 3. Draw the screen

li $a0, 2
li $a1, 2
jal draw_board_state   
jal draw_player

# 4. Sleep
sleep:    
li $v0, 32      
li $a0, 17 
syscall

# 5. Go back to Step 1

j game_loop
    

# (int min, int max)
rand:
move $t0, $a0 # store the offset from 0,
addi $a1, $a1, 1
sub $a1, $a1, $a0 # calculate the distance between the min and max
li $v0, 42
li $a0, 0
syscall # produce the random number in $a0
add $v0, $a0, $t0 # shift it into the range
jr $ra


advance_row:
addi $sp, $sp, -12 # allocate memory on the stack for $s0, $s1, $ra
sw $ra, 0($sp) # push ra onto the stack
sw $s0, 4($sp) # push s0 onto the stack
sw $s1, 8($sp) # push s1 onto the stack

la $t0, BOARD_STATE + 6 # t0 = address of the second row
la $t1, BOARD_STATE + 97 # t1 = address of the last row
advance_row_copy_down_loop:
lb $t2, -7($t1) # load the cell state from the row above
sb $t2, 0($t1) # store the cell state from the row above
subi $t1, $t1, 1 # move the next cell
bne  $t0, $t1, advance_row_copy_down_loop

# new top row
la $s0, BOARD_STATE # s0 = address of the very first cell state
la $s1, BOARD_STATE + 7 # s1 = address of the last cell state of the first row
advance_row_new_row_loop:
li $a0, 1 # min value for random number
li $a1, 4 # max value for random number
jal rand
sb $v0, 0($s0)
addi $s0, $s0, 1
bne $s0, $s1, advance_row_new_row_loop

lw $ra, 0($sp) # load ra from the stack
lw $s0, 4($sp) # load s0 from the stack
lw $s1, 8($sp)
addi $sp, $sp, 12# load s1 from the stack
jr $ra



# (int x, int y, int length, Color color)p
draw_vertical_line:
lw $t0, ADDR_DSPL # $t0 = base address for display
sll $a0, $a0, 2 # $a0 = $a0 * 4, translate x cordinate to byte offset
sll $a1, $a1, 7 # $a1 = $a1 * 128, translate y cordinate to byte offset
add $t0, $t0, $a0 # add the x offset into the current drawing address
add $t0, $t0, $a1 # add the y offset into the current drawing address
draw_vertical_line_loop_start:
beq $a2, $zero, draw_vertical_line_loop_end
sw $a3, 0($t0) # draw the pixel
addi $t0, $t0, 128 # move the drawing address down a row 
subi $a2, $a2, 1 # decrement the length
j draw_vertical_line_loop_start
draw_vertical_line_loop_end:
jr $ra

    
# (int x, int y, int length, Color color)
draw_horizontal_line:
lw $t0, ADDR_DSPL # $t0 = base address for display
sll $a0, $a0, 2 # $a0 = $a0 * 4, translate x cordinate to byte offset
sll $a1, $a1, 7 # $a1 = $a1 * 128, translate y cordinate to byte offset
add $t0, $t0, $a0 # add the x offset into the current drawing address
add $t0, $t0, $a1 # add the y offset into the current drawing address
draw_horizontal_line_loop_start:
beq $a2, $zero, draw_horizontal_line_loop_end
sw $a3, 0($t0) # draw the pixel
addi $t0, $t0, 4 # move the drawing address to the next square 
subi $a2, $a2, 1 # decrement the length
j draw_horizontal_line_loop_start
draw_horizontal_line_loop_end:
jr $ra


# (int x, int y, int width, int height)
draw_box_outline:
addi $sp, $sp, -20
sw $ra, 0($sp)
sw $s0, 4($sp)
sw $s1, 8($sp)
sw $s2, 12($sp)
sw $s3, 16($sp)

move $s0, $a0
move $s1, $a1
move $s2, $a2
move $s3, $a3

li $a3, 0x006B7280
jal draw_horizontal_line

move $a0, $s0
move $a1, $s1
move $a2, $s3
li $a3, 0x006B7280 # store grey colour
jal draw_vertical_line

move $a0, $s0
move $a1, $s1
move $a2, $s2
add $a1, $a1, $s3
subi $a1, $a1, 1
li $a3, 0x006B7280 # store grey colour
jal draw_horizontal_line

move $a0, $s0
move $a1, $s1
move $a2, $s3
add $a0, $a0, $s2
subi $a0, $a0, 1
li $a3, 0x006B7280 # store grey colour
jal draw_vertical_line

lw $ra, 0($sp)
lw $s0, 4($sp)
lw $s1, 8($sp)
lw $s2, 12($sp)
lw $s3, 16($sp)
addi $sp, $sp, 20

jr $ra 


# (int x, int y)
draw_board_state:
lw $t0, ADDR_DSPL # $t0 = base address for display
la $t1, BOARD_STATE # $t1 = base address of board state
sll $a0, $a0, 2 # $a0 = $a0 * 4, translate x cordinate to byte offset
sll $a1, $a1, 7 # $a1 = $a1 * 128, translate y cordinate to byte offset
add $t0, $t0, $a0 # add the x offset into the current drawing address
add $t0, $t0, $a1 # add the y offset into the current drawing address

# 7 x 14
li $t3, 14

draw_board_state_outer_loop_begin:

li $s0, 7

beq $t3, $zero, draw_board_state_outer_loop_end

draw_board_state_inner_loop_begin:

beq $s0, $zero, draw_board_state_inner_loop_end

lb $t2, 0($t1)
beq $t2, 1, red_state_case
beq $t2, 2, green_state_case
beq $t2, 3, blue_state_case
beq $t2, 4, yellow_state_case
empty_state_case:
li $t2, 0x000000
sw $t2, 0($t0)
j draw_board_state_switch_case_end
red_state_case:
li $t2, 0xFF0000
sw $t2, 0($t0)
j draw_board_state_switch_case_end
green_state_case:
li $t2, 0x00FF00
sw $t2, 0($t0)
j draw_board_state_switch_case_end
blue_state_case:
li $t2, 0x0000FF
sw $t2, 0($t0)
j draw_board_state_switch_case_end
yellow_state_case:
li $t2, 0xFFFF00
sw $t2, 0($t0)
draw_board_state_switch_case_end:

subi $s0, $s0, 1
addi $t0, $t0, 4
addi $t1, $t1, 1
j draw_board_state_inner_loop_begin

draw_board_state_inner_loop_end:

addi $t0, $t0, 100
subi $t3, $t3, 1
j draw_board_state_outer_loop_begin

draw_board_state_outer_loop_end:

jr $ra


draw_player:
addi $sp, $sp, -4
sw $ra, 0($sp)

lw $a0, PLAYER_POSITION
addi $a0, $a0, 2
li $a1, 15
li $a2, 1
li $a3, 0xFFFFFFFF
jal draw_horizontal_line

lw $ra, 0($sp)
addi $sp, $sp, 4

jr $ra

redraw_screen:
lw $t0, ADDR_DSPL
li $t1, 1024
redraw_screen_loop:
sw $zero, 0($t0)
addi $t0, $t0, 4
addi $t1, $t1, -1
bne, $t1, $zero, redraw_screen_loop

jr $ra
  

draw_pause:
lw $t0, ADDR_DSPL
addi $t0, $t0, 1688
li $t1, 0xFFFFFFFF

# very stupid but easy way to do this
# draw p
sw $t1, 0($t0)
sw $t1, 128($t0)
sw $t1, 256($t0)
sw $t1, 384($t0)
sw $t1, 512($t0)
sw $t1, 4($t0)
sw $t1, 260($t0)
sw $t1, 136($t0)

# a
sw $t1, 144($t0)
sw $t1, 272($t0)
sw $t1, 400($t0)
sw $t1, 528($t0)
sw $t1, 20($t0)
sw $t1, 152($t0)
sw $t1, 280($t0)
sw $t1, 408($t0)
sw $t1, 536($t0)
sw $t1, 276($t0)
#u
sw $t1, 32($t0)
sw $t1, 160($t0)
sw $t1, 288($t0)
sw $t1, 416($t0)
sw $t1, 548($t0)
sw $t1, 40($t0)
sw $t1, 168($t0)
sw $t1, 296($t0)
sw $t1, 424($t0)
#s
sw $t1, 52($t0)
sw $t1, 56($t0)
sw $t1, 176($t0)
sw $t1, 308($t0)
sw $t1, 304($t0)
sw $t1, 312($t0)
sw $t1, 440($t0)
sw $t1, 560($t0)
sw $t1, 564($t0)
#e
sw $t1, 64($t0)
sw $t1, 68($t0)
sw $t1, 72($t0)
sw $t1, 192($t0)
sw $t1, 320($t0)
sw $t1, 324($t0)
sw $t1, 328($t0)
sw $t1, 448($t0)
sw $t1, 576($t0)
sw $t1, 580($t0)
sw $t1, 584($t0)
jr $ra

keyboard_controller:
addi $sp, $sp, -4
sw $ra, 0($sp)

lw $t0, ADDR_KBRD
lw $t1, 0($t0)
bne $t1, 1, keyboard_controller_end
lw $t1, 4($t0)
beq $t1, 'q', exit
beq $t1, 'p', pause
lw $t2, PAUSE
bne $t2, 0, keyboard_controller_end
#beq $t1, 'a', count_pressed
#beq $t1, 'd', count_pressed
#beq $t1, 's', count_pressed
#beq $t1, 'w', count_pressed

movement_key_controller:
lw $t2, PLAYER_POSITION
beq $t1, 'a', move_left
beq $t1, 'd', move_right
beq $t1, 's', pick_up_keypressed
beq $t1, 'w', throw_bubble

li $a0, 1
li $a1, 1
li $a2, 9
li $a3, 16
jal draw_box_outline # not really understandiong why this is here?
j keyboard_controller_end
move_left:
beq $t2, 0, keyboard_controller_end
subi $t2, $t2, 1
sw $t2, PLAYER_POSITION
j keyboard_controller_end
move_right:
beq $t2, 6, keyboard_controller_end
addi $t2, $t2, 1
sw $t2, PLAYER_POSITION
j keyboard_controller_end
pick_up_keypressed:
jal pick_up
j keyboard_controller_end
pause:
lw $t2, PAUSE
beq $t2, 0, paused_game
sw $zero, PAUSE
jal redraw_screen
j keyboard_controller_end
paused_game:
li $t2, 1
sw $t2, PAUSE
jal redraw_screen
jal draw_pause
j keyboard_controller_end
throw_bubble:
lw $t2, BUBBLES_HELD
beq, $t2, $zero, keyboard_controller_end
lw $t4, COLOR_HELD
la $t0, BOARD_STATE +91
lw $t1, PLAYER_POSITION
add $t0, $t0, $t1
li $t1, 14
throw_check_loop:
beq $t1, $zero, trigger_explode # so it checks if we loop all the way back so will be empty 
#then we want a count, and we want to keep track of the bubbles we loop through
lb $t3, 0($t0)
beq $t3, $zero, look_up # its empty so look at the one above untill find one not empty

bne $t3, $t4 , trigger_explode
addi $t2, $t2, 1
subi $t0, $t0, 7
subi $t1, $t1, 1
j throw_check_loop
j keyboard_controller_end

look_up:
lw $t5, BUBBLES_HELD
bne $t2, $t5,trigger_explode
subi $t0, $t0, 7
subi $t1, $t1, 1
j throw_check_loop


trigger_explode:
bge $t2, 3, bubble_explode
j throw_less_than_three
# check if bubbles held is greater than 2, 
#if grater than two all should just dissapear by setting bubbles held to 0, 
#if less than 3, load bubbles hled and call make vertical line at the top
bubble_explode:
lw $t5, BUBBLES_HELD
sub $t5, $t2, $t5
bubble_explode_loop:
beq $t5, $zero, bubble_explode_done
addi $t0, $t0, 7
sb $zero, 0($t0)
subi $t5, $t5, 1
j bubble_explode_loop
bubble_explode_done:
sw $zero, BUBBLES_HELD
sw $zero, COLOR_HELD
j keyboard_controller_end

throw_less_than_three:
add $t0, $t0, 7

la $t6, BOARD_STATE + 98
bgeu $t0, $t6, game_over

sb $t4, 0($t0)

la $t6, BOARD_STATE + 91
bgeu $t0, $t6, game_over

sub $t2, $t2, 1
beq $t2, $zero, bubble_explode_done

j throw_less_than_three

count_pressed:
lw $t3, KEYS_PRESSED
li $t4, 10
addi $t3, $t3, 1
sw $t3, KEYS_PRESSED
bne $t3, $t4, movement_key_controller
sw $zero, KEYS_PRESSED

addi $sp, $sp, -4
sw $t1, 0($sp)
jal advance_row
lw $t1, 0($sp)
addi $sp, $sp, 4

j movement_key_controller
exit:
li $v0, 10 # terminate the program 
syscall
game_over:
jal redraw_screen
jal draw_game_over
jal draw_retry

game_over_keyboard_control:
# work in progress 
lw $t0, ADDR_KBRD
lw $t1, 0($t0)
bne $t1, 1, game_over_keyboard_control
lw $t1, 4($t0)
beq $t1, 'r', restart
beq $t1, 'q', exit
j game_over_keyboard_control
#currently just quit but might want to change later to display pixels and stuff.
keyboard_controller_end:

lw $ra, 0($sp)
addi $sp, $sp, 4

jr $ra


pick_up:
la $t0, BOARD_STATE + 91
lw $t1, PLAYER_POSITION
add $t0, $t0, $t1
li $t1, 14
li $t4, 0

pick_up_loop_search_begin:
beq $t1, 0, pick_up_done
lb $t2, 0($t0)
bne $t2, 0, pick_up_loop_search_end
subi $t1, $t1, 1
subi $t0, $t0, 7
j pick_up_loop_search_begin

pick_up_loop_search_end:
lw $t5, BUBBLES_HELD
beq $t5, $zero, pick_up_accepted

lw $t6, COLOR_HELD
bne $t6, $t2, pick_up_done

pick_up_accepted:
sw $t2, COLOR_HELD
move $t3, $t2
li $t4, 1
sb $zero, 0($t0)
subi $t1, $t1, 1
subi $t0, $t0, 7

pick_up_loop_collect_begin:
beq $t1, 0, pick_up_done
lb $t2, 0($t0)
bne $t2, $t3, pick_up_loop_collect_end
sb $zero, 0($t0)
subi $t1, $t1, 1
subi $t0, $t0, 7
addi $t4, $t4, 1
j pick_up_loop_collect_begin

pick_up_loop_collect_end:

pick_up_done:
lw $t5, BUBBLES_HELD
add $t5, $t5, $t4
sw $t5, BUBBLES_HELD
jr $ra
draw_game_over:
lw $t0, ADDR_DSPL
addi $t0, $t0, 1160
li $t1, 0xFFFFFFFF

# draw G
sw $t1, 0($t0)
sw $t1, 128($t0)
sw $t1, 256($t0)
sw $t1, 384($t0)
sw $t1, 512($t0)
sw $t1, 4($t0)
sw $t1, 8($t0)
sw $t1, 264($t0)
sw $t1, 392($t0)
sw $t1, 516($t0)
sw $t1, 520($t0)

# a
sw $t1, 144($t0)
sw $t1, 272($t0)
sw $t1, 400($t0)
sw $t1, 528($t0)
sw $t1, 20($t0)
sw $t1, 152($t0)
sw $t1, 280($t0)
sw $t1, 408($t0)
sw $t1, 536($t0)
sw $t1, 276($t0)
#m
sw $t1, 32($t0)
sw $t1, 160($t0)
sw $t1, 164($t0)
sw $t1, 168($t0)
sw $t1, 40($t0)
sw $t1, 168($t0)
sw $t1, 288($t0)
sw $t1, 416($t0)
sw $t1, 296($t0)
sw $t1, 424($t0)
sw $t1, 544($t0)
sw $t1, 552($t0)
#e
sw $t1, 48($t0)
sw $t1, 52($t0)
sw $t1, 56($t0)
sw $t1, 176($t0)
sw $t1, 304($t0)
sw $t1, 308($t0)
sw $t1, 432($t0)
sw $t1, 560($t0)
sw $t1, 564($t0)
sw $t1, 568($t0)
sw $t1, 312($t0)

#e
sw $t1, 64($t0)
sw $t1, 68($t0)
sw $t1, 72($t0)
sw $t1, 192($t0)
sw $t1, 320($t0)
sw $t1, 324($t0)
sw $t1, 448($t0)
sw $t1, 576($t0)
sw $t1, 580($t0)
sw $t1, 584($t0)
sw $t1, 328($t0)
#n
sw $t1, 80($t0)
sw $t1, 208($t0)
sw $t1, 336($t0)
sw $t1, 464($t0)
sw $t1, 592($t0)
sw $t1, 212($t0)
sw $t1, 344($t0)
sw $t1, 92($t0)
sw $t1, 220($t0)
sw $t1, 348($t0)
sw $t1, 476($t0)
sw $t1, 604($t0)
# draw D
sw $t1, 100($t0)
sw $t1, 228($t0)
sw $t1, 356($t0)
sw $t1, 484($t0)
sw $t1, 612($t0)
sw $t1, 616($t0)
sw $t1, 104($t0)
sw $t1, 236($t0)
sw $t1, 364($t0)
sw $t1, 492($t0)
jr $ra


draw_retry:
lw $t0, ADDR_DSPL
addi $t0, $t0, 2236
li $t1, 0xFFFFFFFF

# draw r
sw $t1, 0($t0)
sw $t1, 128($t0)
sw $t1, 256($t0)
sw $t1, 384($t0)
sw $t1, 512($t0)
sw $t1, 4($t0)
sw $t1, 260($t0)
sw $t1, 136($t0)
sw $t1, 392($t0)
sw $t1, 520($t0)

jr $ra

restart:
sw $zero, BUBBLES_HELD
sw $zero, COLOR_HELD
sw $zero, PAUSE
sw $zero, KEYS_PRESSED
sw $zero, ROW_CLOCK
li $t0, 3
sw $t0, PLAYER_POSITION
la $t0, BOARD_STATE
la $t1, BOARD_STATE + 98
restart_board_loop: # basically clears the board and all the vairbales
sb $zero, 0($t0)
addi $t0, $t0, 1
bne $t0, $t1, restart_board_loop
jal redraw_screen
j main



