module uart_tx(
    input  clk,  // 27MHz clock
    output tx    // UART transmit pin
);
    // 27MHz / 9600 baud = 2812 ticks per bit
    localparam CLKS_PER_BIT = 14'd2812;

    // "Hello World\n" in ASCII
    // H=72 e=101 l=108 l=108 o=111 space=32 W=87 o=111 r=114 l=108 d=100 \n=10
    localparam MSG_LEN = 12;
    reg [7:0] msg [0:MSG_LEN-1];
    initial begin
        msg[0]  = 8'd72;  // H
        msg[1]  = 8'd101; // e
        msg[2]  = 8'd108; // l
        msg[3]  = 8'd108; // l
        msg[4]  = 8'd111; // o
        msg[5]  = 8'd32;  // space
        msg[6]  = 8'd87;  // W
        msg[7]  = 8'd111; // o
        msg[8]  = 8'd114; // r
        msg[9]  = 8'd108; // l
        msg[10] = 8'd100; // d
        msg[11] = 8'd10;  // newline
    end

    // state machine states
    localparam IDLE      = 3'd0;
    localparam START_BIT = 3'd1;
    localparam DATA_BITS = 3'd2;
    localparam STOP_BIT  = 3'd3;
    localparam DELAY     = 3'd4;

    reg [2:0]  state    = IDLE;
    reg [13:0] clk_cnt  = 14'd0; // counts ticks per bit
    reg [2:0]  bit_idx  = 3'd0;  // c   urrent bit being sent 0-7
    reg [3:0]  msg_idx  = 4'd0;  // current character being sent
    reg [7:0]  tx_data  = 8'd0;  // current byte being sent
    reg        tx_reg   = 1'b1;  // TX line idle high
    reg [24:0] delay_cnt = 25'd0; // 1 second delay between messages

    assign tx = tx_reg;

    always @(posedge clk) begin
        case(state)

            // wait for delay then load next character
            IDLE: begin
                tx_reg  <= 1'b1; // TX idle high
                clk_cnt <= 14'd0;
                bit_idx <= 3'd0;
                tx_data <= msg[msg_idx]; // load character
                state   <= START_BIT;
            end

            // send start bit (always 0)
            START_BIT: begin
                tx_reg <= 1'b0; // start bit
                if(clk_cnt == CLKS_PER_BIT) begin
                    clk_cnt <= 14'd0;
                    state   <= DATA_BITS;
                end else
                    clk_cnt <= clk_cnt + 14'd1;
            end

            // send 8 data bits LSB first
            DATA_BITS: begin
                tx_reg <= tx_data[bit_idx]; // send one bit at a time
                if(clk_cnt == CLKS_PER_BIT) begin
                    clk_cnt <= 14'd0;
                    if(bit_idx == 3'd7) begin
                        bit_idx <= 3'd0;
                        state   <= STOP_BIT;
                    end else
                        bit_idx <= bit_idx + 3'd1;
                end else
                    clk_cnt <= clk_cnt + 14'd1;
            end

            // send stop bit (always 1)
            STOP_BIT: begin
                tx_reg <= 1'b1; // stop bit
                if(clk_cnt == CLKS_PER_BIT) begin
                    clk_cnt <= 14'd0;
                    // move to next character
                    if(msg_idx == MSG_LEN - 1) begin
                        msg_idx <= 4'd0;   // reset to start of message
                        state   <= DELAY;  // wait 1 second before repeating
                    end else begin
                        msg_idx <= msg_idx + 4'd1;
                        state   <= IDLE;
                    end
                end else
                    clk_cnt <= clk_cnt + 14'd1;
            end

            // 1 second delay between messages
            DELAY: begin
                tx_reg <= 1'b1;
                if(delay_cnt == 25'd27000000) begin
                    delay_cnt <= 25'd0;
                    state     <= IDLE;
                end else
                    delay_cnt <= delay_cnt + 25'd1;
            end

            default: state <= IDLE;
        endcase
    end
endmodule