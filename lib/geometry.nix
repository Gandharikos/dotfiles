_: {
  /*
    Format two coordinates as a space-separated pair.

    # Arguments
    - [x, y] Coordinates in horizontal, vertical order.

    # Type
    `vec2 :: Number -> Number -> String`

    # Example
    ```nix
    vec2 1920 0
    => "1920 0"
    ```
  */
  vec2 = x: y: "${toString x} ${toString y}";
}
