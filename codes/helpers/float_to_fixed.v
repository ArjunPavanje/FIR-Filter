module float_to_fixed #(
    parameter A = 2,
    parameter B = 14,
    parameter WIDTH = 64,
    parameter EXPONENT_SIZE = 11,
    parameter MANTISSA_SIZE = 52,
    parameter BIAS = 11'd1023
) (
    input  [WIDTH-1:0] num,
    output [  A+B-1:0] fixed_point_result
);

  // some usefull parameters whose use will be seen later
  localparam UNSIGNED_INT_BITS = A - 1;
  localparam UNSIGNED_SIZE = UNSIGNED_INT_BITS + B;
  localparam EXTRA_SIZE = 2 * UNSIGNED_SIZE;
  localparam SIGNED_SIZE = A + B;
  localparam SIGNIFICAND_SIZE = MANTISSA_SIZE + 1;
  
  localparam INIT_POS = (EXTRA_SIZE > SIGNIFICAND_SIZE) ? SIGNIFICAND_SIZE - 1 : EXTRA_SIZE - 1;
  localparam TARGET_POS = UNSIGNED_SIZE + B;
  localparam signed [31:0] BASE_SHIFT = INIT_POS - TARGET_POS;

  localparam MAX_NEG = {1'b1, {(SIGNED_SIZE - 1) {1'b0}}};
  localparam MAX_POS = {1'b0, {(SIGNED_SIZE - 1) {1'b1}}};

  wire sign;
  wire [EXPONENT_SIZE-1:0] exponent, unbiased_exponent;
  wire [MANTISSA_SIZE-1:0] mantissa;
  wire [SIGNIFICAND_SIZE-1:0] significand;

  assign sign = num[WIDTH-1];
  assign exponent = num[WIDTH-2-:EXPONENT_SIZE];
  assign unbiased_exponent = exponent - 1023;
  assign mantissa = num[MANTISSA_SIZE-1:0];
  assign significand = {|exponent, mantissa};  // accounting for denormal numbers


  reg [SIGNED_SIZE-1:0] fpr;
  reg [EXTRA_SIZE - 1:0] initial_fpr, unsigned_fpr, shifted_fpr;
  reg round;
  wire overflow, denormal;
  reg signed [31:0] actual_shift;

  // checking for overflow
  assign overflow = ($signed(unbiased_exponent) >= (A - 1));

  always @(*) begin

    // checking if significand is larger than fpr (unrounded) size
    // if it is not pad with zeros, else truncate significand
    if (EXTRA_SIZE > SIGNIFICAND_SIZE)
      initial_fpr = {{(EXTRA_SIZE - SIGNIFICAND_SIZE) {1'b0}}, significand};
    else initial_fpr = significand[(SIGNIFICAND_SIZE-1)-:EXTRA_SIZE];

    // handling overflow and non-overflow cases seperately
    if (~overflow) begin

      actual_shift = BASE_SHIFT - $signed(unbiased_exponent);
      
      if (actual_shift >= 0)
          shifted_fpr = initial_fpr >> actual_shift;
      else
          shifted_fpr = initial_fpr << (-actual_shift);

      // rounding (for accuracy)
      round = shifted_fpr[UNSIGNED_SIZE-1];

      // so basically our approach is basically finding fixed point in Q(A-1, B) format (assuming unsigned)
      // then a 0 is appended in the start, based on sign bit, it is converted to 2's complement format
      unsigned_fpr = {1'b0, (shifted_fpr[(EXTRA_SIZE-1)-:UNSIGNED_SIZE] + round)};

      // finally finding signed fixed point number
      fpr = sign ? ((~unsigned_fpr + 1)) : unsigned_fpr;
    end  // handling overflow
    else fpr = sign ? MAX_NEG : MAX_POS;
  end

  assign fixed_point_result = fpr;

endmodule