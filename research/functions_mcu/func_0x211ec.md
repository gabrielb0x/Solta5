# func_0x211ec

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800211ec) | `0x000211ec` |
| code size | 6 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40004c00 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x216e4` (bl @0x000217c0)


## Disassembly

```asm
  211ec:  ldr r1, [pc, #4]                  -> peripheral
  211ee:  str r0, [r1, #4]                  
  211f0:  bx lr                             
  ; --- literal pool @0x211f4 (1 words) - OUTSIDE function bounds ---
  211f4:  .word 0x40004c00  ; peripheral
```
