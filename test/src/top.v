module top(
    input clk,
    input rst_n,
    output uart_tx,
    inout dht_pin,
   output [2:0] leds       
);
    wire [31:0] mem_addr, cpu_out_data, cpu_in_data;
    wire [3:0]  mem_wstrb;
    wire [31:0] mem_data, uart_data, dht_data;
    (* keep = "true" *) wire sel_mem;
    (* keep = "true" *) wire sel_uart;
    (* keep = "true" *) wire sel_dht;
    wire cpu_mem_rstrb; 
    wire uart_busy;
    FemtoRV32 #(
        .RESET_ADDR(32'h00000000) 
    ) cpu (
        .clk(clk),
        .reset(rst_n),
        .mem_addr(mem_addr),
        .mem_wdata(cpu_out_data),
        .mem_wmask(mem_wstrb),
        .mem_rdata(cpu_in_data),
        .mem_rstrb(cpu_mem_rstrb),
        .mem_rbusy(1'b0),
        .mem_wbusy(uart_busy)
    );

    // Decoder
   (* syn_preserve = 1 *)
    device_select decoder (
        .addr(mem_addr),
        .s0_sel_mem(sel_mem),
        .s1_sel_uart(sel_uart),
        .s2_sel_dht(sel_dht)
    );

// Sửa lại để CPU có thể đọc được cả DHT11 và UART (nếu cần)
     assign cpu_in_data = sel_mem  ? mem_data  : 
                     sel_dht  ? dht_data  : 
                     sel_uart ? uart_data : 32'h0;

// Và gán một giá trị giả cho uart_data nếu module uart_tx chưa có đầu ra data
     assign uart_data = 32'h0;
    // Memory
    Memory ram_rom (
        .clk(clk), 
        .addr(mem_addr), 
        .wdata(cpu_out_data),
        .wstrb(sel_mem ? mem_wstrb : 4'b0000), // <--- SỬA LẠI DÒNG NÀY: Chỉ cho phép ghi khi sel_mem = 1
        .rdata(mem_data)
    );

    // UART - Chỉ lấy bit 0 của wstrb để làm lệnh ghi byte
    uart_tx module_uart (
        .clk(clk),
        .wr_en(sel_uart && mem_wstrb[0]), 
        .din(cpu_out_data[7:0]),
        .tx_pin(uart_tx),
        .busy(uart_busy)
    );

    // DHT11
    dht11_controller module_dht (
        .clk(clk), .rst_n(rst_n),
        .dht_io(dht_pin), .data_out(dht_data)
    );
    // Nối sel_uart và sel_dht vào các chân LED của Tang Nano 9K
// Giả sử LED trên kit là chân 10, 11... (Kiểm tra lại sơ đồ kit của bạn)
     assign leds[0] = sel_mem;
     assign leds[1] = sel_uart;
     assign leds[2] = sel_dht;
endmodule