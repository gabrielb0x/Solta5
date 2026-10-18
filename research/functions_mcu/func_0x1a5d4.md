# func_0x1a5d4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001a5d4) | `0x0001a5d4` |
| code size | 12 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40012400 - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x1e298` (bl @0x0001e29a)


## Disassembly

```asm
  1a5d4:  ldr r0, [pc, #8]                  -> peripheral
  1a5d6:  ldr r1, [r0, #0x18]               
  1a5d8:  movs r2, #0x20                    
  1a5da:  orrs r1, r2                       
  1a5dc:  str r1, [r0, #0x18]               
  1a5de:  bx lr                             
  ; --- literal pool @0x1a5e0 (1 words) - OUTSIDE function bounds ---
  1a5e0:  .word 0x40012400  ; peripheral
```
