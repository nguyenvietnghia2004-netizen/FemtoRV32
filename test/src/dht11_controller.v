module dht11_controller(
    input clk,          // 27MHz
    input rst_n,
    inout dht_io,
    output reg [31:0] data_out
);
    parameter CLK_FREQ = 27; 
    
    reg [31:0] timer;
    reg [5:0]  bit_cnt;
    reg [39:0] shift_reg;
    reg [3:0]  state;
    reg [15:0] us_cnt; 

    reg dht_en, dht_out;
    assign dht_io = dht_en ? dht_out : 1'bz;
    
    // TẦNG 1: SYNCHRONIZER
    reg dht_sync1, dht_sync2;
    always @(posedge clk) begin
        dht_sync1 <= dht_io;
        dht_sync2 <= dht_sync1;
    end
    
    // TẦNG 2: DEBOUNCER
    reg [5:0] filter_cnt;
    reg dht_in; 
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            filter_cnt <= 0;
            dht_in <= 1; 
        end else begin
            if (dht_sync2 == dht_in) begin
                filter_cnt <= 0;
            end else begin
                filter_cnt <= filter_cnt + 1;
                if (filter_cnt == 27) begin 
                    dht_in <= dht_sync2;
                    filter_cnt <= 0;
                end
            end
        end
    end

    // TẦNG 3: FSM (Đã fix lỗi RC Delay)
    localparam IDLE = 0, START = 1, WAIT_PULLUP = 2;
    localparam ACK_WAIT_LOW = 3, ACK_WAIT_HIGH = 4, ACK_WAIT_DATA = 5;
    localparam READ_BIT = 6, DONE = 7;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            timer <= 0;
            data_out <= 0;
            dht_en <= 0;
        end else begin
            case(state)
                IDLE: begin
                    dht_en <= 0;
                    timer <= timer + 1;
                    if (timer > 2000000 * CLK_FREQ) begin 
                        timer <= 0;
                        state <= START;
                    end
                end
                
                START: begin 
                    dht_en <= 1;
                    dht_out <= 0;
                    timer <= timer + 1;
                    if (timer > 18000 * CLK_FREQ) begin
                        dht_en <= 0;
                        timer <= 0;
                        state <= WAIT_PULLUP; // --- MẤU CHỐT Ở ĐÂY ---
                    end
                end

                WAIT_PULLUP: begin 
                    // Kiên nhẫn chờ điện trở kéo mức điện áp lên 1 hoàn toàn
                    timer <= timer + 1;
                    if (dht_in == 1) begin
                        timer <= 0;
                        state <= ACK_WAIT_LOW;
                    end else if (timer > 200 * CLK_FREQ) begin
                        state <= IDLE; // Tránh treo mạch nếu đứt dây
                    end
                end

                ACK_WAIT_LOW: begin 
                    timer <= timer + 1;
                    if (timer > 500 * CLK_FREQ) state <= IDLE;
                    else if (!dht_in) begin
                        timer <= 0;
                        state <= ACK_WAIT_HIGH;
                    end
                end

                ACK_WAIT_HIGH: begin 
                    timer <= timer + 1;
                    if (timer > 500 * CLK_FREQ) state <= IDLE;
                    else if (dht_in) begin
                        timer <= 0;
                        state <= ACK_WAIT_DATA;
                    end
                end

                ACK_WAIT_DATA: begin 
                    timer <= timer + 1;
                    if (timer > 500 * CLK_FREQ) state <= IDLE;
                    else if (!dht_in) begin
                        timer <= 0;
                        bit_cnt <= 0;
                        us_cnt <= 0;
                        state <= READ_BIT;
                    end
                end

                READ_BIT: begin
                    timer <= timer + 1;
                    if (timer > 100000 * CLK_FREQ) state <= IDLE; 

                    if (dht_in) begin
                        us_cnt <= us_cnt + 1; 
                    end else if (us_cnt > 0) begin
                        shift_reg <= {shift_reg[38:0], (us_cnt > 40 * CLK_FREQ ? 1'b1 : 1'b0)};
                        us_cnt <= 0;
                        
                        bit_cnt <= bit_cnt + 1;
                        if (bit_cnt == 39) state <= DONE;
                    end
                end

                DONE: begin
                    if ( ((shift_reg[39:32] + shift_reg[31:24] + shift_reg[23:16] + shift_reg[15:8]) & 8'hFF) == shift_reg[7:0] ) begin
                        data_out <= shift_reg[39:8];
                    end else begin
                        data_out <= 32'hFFFFFFFF; 
                    end
                    
                    timer <= 0;
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule