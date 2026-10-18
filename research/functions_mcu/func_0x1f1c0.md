# func_0x1f1c0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001f1c0) | `0x0001f1c0` |
| code size | 6 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40004800 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x1f600` (bl @0x0001f67e)


## Disassembly

```asm
  1f1c0:  ldr r1, [pc, #4]                  -> peripheral
  1f1c2:  str r0, [r1, #4]                  
  1f1c4:  bx lr                             
  ; --- literal pool @0x1f1c8 (1 words) - OUTSIDE function bounds ---
  1f1c8:  .word 0x40004800  ; peripheral
```
