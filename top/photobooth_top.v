module photobooth_top #(
    parameter RESOLUTION = "640x480",
    parameter bits_per_pixel = 9
) (
    input  wire        CLOCK_50,
    input  wire [ 0:0] GPIO_0,
    input  wire [ 0:0] KEY,
    input  wire [ 9:0] SW,
    output wire [ 7:0] VGA_R,
    output wire [ 7:0] VGA_G,
    output wire [ 7:0] VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS,
    output wire        VGA_BLANK_N,
    output wire        VGA_SYNC_N,
    output wire        VGA_CLK,
    output wire [12:0] DRAM_ADDR,
    output wire [ 1:0] DRAM_BA,
    output wire        DRAM_CAS_N,
    output wire        DRAM_CKE,
    output wire        DRAM_CLK,
    output wire        DRAM_CS_N,
    inout  wire [15:0] DRAM_DQ,
    output wire        DRAM_LDQM,
    output wire        DRAM_RAS_N,
    output wire        DRAM_UDQM,
    output wire        DRAM_WE_N, 

    // keyboard
    inout  wire        PS2_CLK, 
    inout  wire        PS2_DAT
);

  assign DRAM_CLK = CLOCK_50;

  wire [24:0] mem_address;
  wire [15:0] mem_writedata, mem_readdata;
  wire mem_write, mem_read, mem_readdatavalid, mem_waitrequest;

  // Platform Designer system sdram_system exports clk, reset, mem, and sdram.
  sdram_system u_sdram_system (
      .clk_clk          (CLOCK_50),
      .reset_reset_n    (KEY[0]),
      .mem_address      (mem_address),
      .mem_byteenable_n (2'b00),
      .mem_chipselect   (mem_read | mem_write),
      .mem_writedata    (mem_writedata),
      .mem_read_n       (~mem_read),
      .mem_write_n      (~mem_write),
      .mem_readdata     (mem_readdata),
      .mem_readdatavalid(mem_readdatavalid),
      .mem_waitrequest  (mem_waitrequest),
      .sdram_addr       (DRAM_ADDR),
      .sdram_ba         (DRAM_BA),
      .sdram_cas_n      (DRAM_CAS_N),
      .sdram_cke        (DRAM_CKE),
      .sdram_cs_n       (DRAM_CS_N),
      .sdram_dq         (DRAM_DQ),
      .sdram_dqm        ({DRAM_UDQM, DRAM_LDQM}),
      .sdram_ras_n      (DRAM_RAS_N),
      .sdram_we_n       (DRAM_WE_N)
  );

  wire [7:0] scan_code; 
  wire scan_valid; 

  PS2_Controller #(.INITIALIZE_MOUSE(0)) u_ps2 (
    .CLOCK_50(CLOCK_50), 
    .reset(~KEY[0]), 
    .the_command(8'h00),
    .send_command(1'b0), 
    .PS2_CLK(PS2_CLK), 
    .PS2_DAT(PS2_DAT), 
    .command_was_sent(), 
    .error_communication_timed_out(), 
    .received_data(scan_code),
    .received_data_en(scan_valid)
  ); 

  reg [9:0] keyboard_sw; 
  reg [9:0] keys_held; 
  reg release_pending; 
  reg [9:0] key_mask; 

  always @(*) begin 
    key_mask = 10'b0; 
    case (scan_code) 
      8'h16: key_mask = 10'b0000000001;
      8'h1E: key_mask = 10'b0000000010;
      8'h26: key_mask = 10'b0000000100;
      8'h25: key_mask = 10'b0000001000;
      8'h2E: key_mask = 10'b0000010000;
      8'h36: key_mask = 10'b0000100000;
      8'h3D: key_mask = 10'b0001000000;
      8'h3E: key_mask = 10'b0010000000;
      8'h46: key_mask = 10'b0100000000;
      8'h45: key_mask = 10'b1000000000; 
      default: key_mask = 10'b0; 
    endcase 
  end 

  always @(posedge CLOCK_50) begin 
    if (!KEY[0]) begin
      keyboard_sw <= 10'b1000000000; // Enable VGA updates after reset.
      keys_held <= 10'b0; 
      release_pending <= 1'b0; 
    end else if (scan_valid) begin 
      if (scan_code == 8'hF0) begin 
        release_pending <= 1'b1; 
      end else begin 
        if (release_pending) begin
          keys_held <= keys_held & ~key_mask; 
        end else begin 
          keyboard_sw <= keyboard_sw ^ (key_mask & ~keys_held); 
          keys_held <= keys_held | key_mask; 
        end 
        release_pending <= 1'b0; 
      end 
    end 
  end

  photobooth #(
      .RESOLUTION(RESOLUTION),
      .bits_per_pixel(bits_per_pixel)
  ) u_photobooth (
      .resetn                 (KEY[0]),
      .clock                  (CLOCK_50),
      .uart                   (GPIO_0[0]),
      .enable_invert          (keyboard_sw[0]),
      .enable_grayscale       (keyboard_sw[1]),
      .enable_blue_filter     (keyboard_sw[2]),
      .enable_green_filter    (keyboard_sw[3]),
      .enable_red_filter      (keyboard_sw[4]),
      .enable_sharpen         (keyboard_sw[5]),
      .enable_blur            (keyboard_sw[6]),
      .enable_edge            (keyboard_sw[7]),
      .enable_blue_only_filter(keyboard_sw[8]),
      .vga_toggle             (keyboard_sw[9]),
      .mem_address            (mem_address),
      .mem_writedata          (mem_writedata),
      .mem_write              (mem_write),
      .mem_read               (mem_read),
      .mem_readdata           (mem_readdata),
      .mem_waitrequest        (mem_waitrequest),
      .mem_readdatavalid      (mem_readdatavalid),
      .VGA_R                  (VGA_R),
      .VGA_G                  (VGA_G),
      .VGA_B                  (VGA_B),
      .VGA_HS                 (VGA_HS),
      .VGA_VS                 (VGA_VS),
      .VGA_BLANK_N            (VGA_BLANK_N),
      .VGA_SYNC_N             (VGA_SYNC_N),
      .VGA_CLK                (VGA_CLK)
  );

endmodule
