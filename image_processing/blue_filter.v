module blue_filter #(
    parameter bits_per_pixel = 9
) (
    input  wire                      enable_red_filter,
    input  wire                      enable_green_filter,
    input  wire                      enable_blue_filter,
    input  wire [bits_per_pixel-1:0] RGB,
    output reg  [bits_per_pixel-1:0] RGB_filtered
);
  parameter bits_per_channel = bits_per_pixel / 3;
  reg [bits_per_pixel-1:0] RGB_grayscaled;

  integer i, sum, average;
  always @(*) begin
    sum = 0;
    for (i = 0; i < 3; i = i + 1) begin
      sum = sum + RGB[bits_per_channel*i+:bits_per_channel];
    end
    average = (sum + 1) / 3;  // add 1 to round to nearest integer instead of truncating
    for (i = 0; i < 3; i = i + 1) begin
      RGB_grayscaled[bits_per_channel*i+:bits_per_channel] = average;
    end
  end

  always @(*) begin
    RGB_filtered = RGB;
    if (enable_red_filter) begin
      RGB_filtered[bits_per_channel*2+:bits_per_channel] = 0;
    end
    if (enable_green_filter) begin
      RGB_filtered[bits_per_channel*1+:bits_per_channel] = 0;
    end
    if (enable_blue_filter) begin
      if (RGB[bits_per_channel*0+:bits_per_channel]>RGB[bits_per_channel*1+:bits_per_channel]
    && RGB[bits_per_channel*0+:bits_per_channel]>RGB[bits_per_channel*2+:bits_per_channel]) begin
        RGB_filtered = RGB;
      end else begin
        RGB_filtered = RGB_grayscaled;
      end
    end
  end
endmodule
