# func_0x19fbe

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080019fbe) | `0x00019fbe` |
| code size | 14 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x1a0f8 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x1de5e` (bl @0x0001de6e)
- `func_0x1de5e` (bl @0x0001de76)
- `func_0x1de5e` (bl @0x0001de92)


## Disassembly

```asm
  19fbe:  push {r4, lr}                     
  19fc0:  movs r2, #0                       
  19fc2:  movs r3, #0x96                    
  19fc4:  mov r1, r2                        
  19fc6:  bl #0x1a0f8                       -> 0x1a0f8 (outside function list)
  19fca:  pop {r4, pc}                      
```
