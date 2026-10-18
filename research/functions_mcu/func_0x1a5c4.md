# func_0x1a5c4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001a5c4) | `0x0001a5c4` |
| code size | 12 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40012400 - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x1a31c` (bl @0x0001a520)


## Disassembly

```asm
  1a5c4:  ldr r0, [pc, #8]                  -> peripheral
  1a5c6:  ldr r1, [r0, #0x18]               
  1a5c8:  movs r2, #8                       
  1a5ca:  orrs r1, r2                       
  1a5cc:  str r1, [r0, #0x18]               
  1a5ce:  bx lr                             
  ; --- literal pool @0x1a5d0 (1 words) - OUTSIDE function bounds ---
  1a5d0:  .word 0x40012400  ; peripheral
```
