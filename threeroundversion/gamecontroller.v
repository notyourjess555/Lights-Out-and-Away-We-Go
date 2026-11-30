// gamecontroller.v  (three round)
// ROLE: 1. decides the game STATE 
//       2. control the 5 traffic LIGHTS
//       3. decides reaction or false start
//
// STATES:
// 
// IDLE   - start screen, waiting for start_pulse
// LIGHTS - lights turn on one by one, per second
// HOLD   - all 5 lights on, wait a random time
// GO     - lights out! start counting the reaction time
// RESULT (update) - show reaction time or "false start", wait for start_pulse
//           1.press start -> next round
//           2. go to FINAL after round 3
// FINAL (new) - 3 rounds done, show final results
//
// VARIABLES:
// ROUNDS (new): track round 1, 2, 3
//              1. IDLE -> LIGHTS for start
//              2. RESULTS -> LIGHTS for round 2, 3 transitions
// FALSE START: player presses during LIGHTS or HOLD -> RESULT with p1_false_start = 1
// TIMEOUT:     nobody presses within TIMEOUT_MS after GO -> RESULT

module gamecontroller(CLOCK_50, resetn, one_millisecond, start_pulse, p1_pulse, 
p1_finished, random_num, state, lights, p1_false_start, p1_or_p2, p2_pulse, p2_finished, p2_false_start, winner, lightTrigger, round, p1_time, p2_time);

    //--------variables---------//

    //inputs
    input CLOCK_50;
    input resetn;
    input one_millisecond;
    input start_pulse;
    input [3:0]random_num;

    //player1
    input p1_pulse;
    input p1_finished;

    //player2
    input p2_pulse;
    input p2_finished;

    //(new)times for two player
    input[15:0] p1_time, p2_time;

    //single/multi
    input p1_or_p2;
    output reg winner; //0 = p1 wins, 1 = p2 wins

    //outputs
    output reg [2:0] state;
    output reg [4:0] lights;

    //false starts
    output reg p1_false_start;
    output reg p2_false_start;

    //for sound
    output reg lightTrigger;

    //(new) round
    output reg [1:0] round;
    

    //----------------------STATES-----------------------//
    //(new) FINAL state
    parameter IDLE = 3'd0, LIGHTS = 3'd1, WAIT = 3'd2, GO = 3'd3, RESULT = 3'd4, FINAL = 3'd5;
    parameter LAST_ROUND = 2'd3; //rounds

    //----------------------CLOCK-----------------------//
    
    parameter ONE_SECOND = 1000; //1ms x 1000 = 1s
    parameter TIMEOUT = 5000; //stop waiting for a key to be pressed after 5 seconds

    //---------------------stopwatch-------------------//

    reg [15:0] current_state_ms; //how long since the current state started
    reg [15:0] wait_ms; //how long WAIT last = the random time wait

    //---------code---------//

    always@(posedge CLOCK_50)
    begin

    lightTrigger <= 1'b0;
    
    //----reset settings----//
        if(!resetn)
        begin
            state <= IDLE;
            lights <= 5'b00000;
            p1_false_start <= 1'b0;
            current_state_ms <= 16'b0;
            wait_ms <= 16'b0;
            p2_false_start <= 1'b0;
            winner <= 1'b0;
            lightTrigger <= 1'b0;
            round <= 2'd1; //reset to round 1
        end

    //----game settings----//
        else
        begin
            if(one_millisecond)
                current_state_ms <= current_state_ms + 1'b1;

            case(state)

            //---start---//
                IDLE:
                begin
                    if(start_pulse)
                    begin
                        lights <= 5'b0;
                        p1_false_start <= 1'b0;
                        current_state_ms <= 16'b0;
                        state <= LIGHTS; 
						p2_false_start <= 1'b0;
						winner <= 1'b0;
                        round <= 2'd1; //reset to round 1
								
                    end
                end
            
            //-----traffic lights turning on-----//
            LIGHTS:
            begin
                if(p1_pulse)
                begin
                    p1_false_start <= 1'b1; //pressed when lights are still turning on
                    if (p1_or_p2 == 1) //if multiplayer
                        winner <= 1'b1;
                    state <= RESULT;
                end
                else if (p2_pulse)
                begin
                    p2_false_start <= 1'b1;
                    if (p1_or_p2 == 1) //if multiplayer
                        winner <= 1'b0;
                    state <= RESULT;
                end
                else if (one_millisecond && current_state_ms == ONE_SECOND -1)
                begin

                    current_state_ms <= 14'b0;
                    lights <= {1'b1, lights[4:1]};
                    lightTrigger <= 1'b1;

                    if(lights==5'b11110)
                    begin
                        wait_ms <= random_num * 14'd500; //TO ADD: the real random num gen
                        state <= WAIT;
                    end
                end
            end

            //-----waiting for random num-----//
            WAIT:
            begin
                if(p1_pulse)
                begin
                    p1_false_start <= 1'b1; //pressed when still waiting
                    if (p1_or_p2 == 1)
                        winner <= 1;
                    state <= RESULT;
                end
                else if (p2_pulse)
                begin
                    p2_false_start <= 1'b1;
                    if (p1_or_p2)
                        winner <= 1'b0;
                    state <= RESULT;
                end
                else if (one_millisecond && current_state_ms == wait_ms)
                begin
                    //LIGHTS OUT AND AWAY WE GOOOOO
                    lights <= 5'b0;
                    current_state_ms <= 14'b00000;
                    state <= GO;
                end
            end

            //-----lights off, start counting or times up-----//

            GO:
            begin
                //(new)check one/two player

                //p1orp2 = 0 -> one player
                if(!p1_or_p2 && p1_finished)
                begin
                    winner <= 1'b0;
                    state <= RESULT;
				end
                //two player mode
                else if (p1_or_p2 && p1_finished && p2_finished)
                begin
					winner <= (p2_time < p1_time); //store 1 if player2 wins
                    state <= RESULT;
                end

                else if (one_millisecond && current_state_ms == TIMEOUT-1)
                begin
                    winner <= (p2_finished && !p1_finished); //timeout, p2 win logic
                    state <= RESULT;
                end
            end

            //-----game done-----//

            RESULT:
            begin
                if(start_pulse)
                begin
                    lights <= 5'b0;

                    //final round
                    if(round == LAST_ROUND)
                        state <= FINAL;

                    //start the next round, reset everything
                    else
                    begin
                        round <= round + 2'd1;
                        p1_false_start <= 1'b0;
                        p2_false_start <= 1'b0;
                        winner <= 1'b0;
                        current_state_ms <= 16'b0;
                        state <= LIGHTS;
                    end

                end
            end

            //-----(new)--all rounds done, display final-----//

            FINAL:
            begin   
                if(start_pulse)
                    state <= IDLE;
            end

            default: state <= IDLE;

        endcase
    end
	end
endmodule