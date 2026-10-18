# func_0x225dc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800225dc) | `0x000225dc` |
| code size | 18 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021040 - peripheral (r2)

## Calls (callees)

- 0x225e6 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x225f4` (bl @0x000227d8)
- `func_0x225f4` (bl @0x000227ee)
- `func_0x225f4` (bl @0x00022802)
- `func_0x225f4` (bl @0x00022812)


## Disassembly

```asm
  225dc:  ldr r2, [pc, #0x10]               -> peripheral
  225de:  cmp r1, #1                        
  225e0:  ldr r1, [r2, #0x20]               
  225e2:  beq #0x225ea                      
  225e4:  bics r1, r0                       
  225e6:  str r1, [r2, #0x20]               
  225e8:  bx lr                             
  225ea:  orrs r1, r0                       
  225ec:  b #0x225e6                        -> 0x225e6 (outside function list)
  ; --- literal pool @0x225f0 (1 words) - OUTSIDE function bounds ---
  225f0:  .word 0x40021040  ; peripheral
```
