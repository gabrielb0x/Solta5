# func_0x21c64

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080021c64) | `0x00021c64` |
| code size | 12 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x200016aa — RAM (r0)

## Calls (callees)

- 0x1a5e4 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x1f71c` (bl @0x000200e4)
- `func_0x1f71c` (bl @0x00020212)


## Disassembly

```asm
  21c64:  push {r4, lr}                     
  21c66:  mov r1, r0                        
  21c68:  ldr r0, [pc, #4]                  -> RAM
  21c6a:  bl #0x1a5e4                       -> 0x1a5e4 (outside function list)
  21c6e:  pop {r4, pc}                      
  ; --- literal pool @0x21c70 (1 words) - OUTSIDE function bounds ---
  21c70:  .word 0x200016aa  ; RAM
```
