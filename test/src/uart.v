module uart_tx (
    input clk,          // 27MHz
    input wr_en,        // Tín hiệu cho phép ghi từ CPU
    input [7:0] din,    // Dữ liệu 8-bit
    output reg tx_pin,  // Chân vật lý TX
    output busy         // Tín hiệu báo bận cho CPU
);
    // Tính toán Baudrate: 27.000.000 / 115.200 ≈ 234
    parameter CLK_PER_BIT = 2812;

    reg [3:0] bit_cnt = 0;
    reg [15:0] clk_cnt = 0;
    reg [7:0] tx_data = 0;
    reg state = 0; // 0: Idle, 1: Transmitting

    initial tx_pin = 1;

    // Kéo tín hiệu busy lên 1 khi state chuyển sang trạng thái truyền
    assign busy = (state == 1); 

    always @(posedge clk) begin
        case (state)
            0: begin // Chờ CPU gửi dữ liệu
                tx_pin <= 1;
                if (wr_en) begin
                    tx_data <= din;
                    state <= 1;
                    clk_cnt <= 0;
                    bit_cnt <= 0;
                end
            end
            1: begin // Đang truyền bit (Start bit, Data bits, Stop bit)
                if (clk_cnt < CLK_PER_BIT - 1) begin
                    clk_cnt <= clk_cnt + 16'd1;              
                end else begin
                    clk_cnt <= 0;
                    if (bit_cnt == 0) tx_pin <= 0; // Start bit
                    else if (bit_cnt <= 8) tx_pin <= tx_data[bit_cnt-1]; // 8 bit dữ liệu
                    else if (bit_cnt == 9) tx_pin <= 1; // Stop bit
                    
                    if (bit_cnt < 10) bit_cnt <= bit_cnt + 4'd1;
                    else state <= 0; // Xong 1 byte
                end
            end
        endcase
    end
endmodule