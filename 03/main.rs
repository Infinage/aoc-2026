use std::io::{Read};
use std::cmp;

type Forest = Vec<Vec<bool>>;

enum ProblemType { Squares, RotatedSquares }

fn main() {
    // Extract the problem type - whether we are solving 1 or 2
    let ptype = std::env::args().nth(1).unwrap_or_default();
    let ptype = match ptype.as_str() {
        "1" => ProblemType::Squares,
        "2" => ProblemType::RotatedSquares,
        _ => {
            eprintln!("Usage `./solution <1|2> < input.txt`");
            return;
        }
    };

    // Read the input
    let stdin = std::io::stdin();
    let mut handle = stdin.lock();
    let mut buffer = String::new();
    _ = handle.read_to_string(&mut buffer).unwrap();

    // Convert raw string into 2D vector of bools
    let forest = parse_forest(&buffer);

    // Solve based on cmd args
    let result = 
        if matches!(ptype, ProblemType::Squares) { count_squares(&forest) } 
        else { count_rotated_squares(&forest) };
    println!("{result}");
}

fn parse_forest(raw: &str) -> Forest {
    raw.lines()
        .map(|line| line.trim().chars().map(|c| c == '#').collect())
        .collect()
}

fn count_squares(forest: &Forest) -> u32 {
    let rows = forest.len();
    if rows == 0 {
        return 0;
    }

    let cols = forest[0].len();
    let mut result = 0u32;
    for i in 0..rows {
        for j in 0..cols {
            if !forest[i][j] { continue; }
            let max_sz = cmp::min(cols - j, rows - i);
            for sz in 1..max_sz {
                if forest[i][j+sz] && forest[i+sz][j] && forest[i+sz][j+sz] {
                    result += 1;
                }
            }
        }
    }

    result
}

fn count_rotated_squares(forest: &Forest) -> u32 {
    let rows = forest.len();
    if rows == 0 {
        return 0;
    }

    let cols = forest[0].len();
    let mut result = 0u32;
    for i in 0..rows {
        for j in 0..cols {
            for sz in 1..cmp::min(cols - j, rows - i) {
                for shift in 0..sz {
                    // (i,j), (i,j+sz), (i+sz,j+sz), (i+sz,j)
                    if forest[i][j+shift] && 
                        forest[i+shift][j+sz] && 
                        forest[i+sz][j+sz-shift] && 
                        forest[i+sz-shift][j] {
                        result += 1;
                    }
                }
            }
        }
    }

    result
}

#[cfg(test)]
mod tests {
    use super::*;

    struct TestCase<'a> {
        input: &'a str, 
        expected: u32,
    }

    #[test]
    fn day3_part1() {
        let test_cases = [
            TestCase {
                expected: 1,
                input: concat!(
                    "#...#\n",
                    ".....\n",
                    ".....\n",
                    ".....\n",
                    "#...#",
                ),
            },  
            TestCase {
                expected: 1,
                input: concat!(
                    ".#..#\n",
                    ".....\n",
                    ".....\n",
                    ".#..#\n",
                    ".....",
                ),
            },  
            TestCase {
                expected: 1,
                input: concat!(
                    ".....\n",
                    ".....\n",
                    ".##..\n",
                    ".##..\n",
                    ".....",
                ),
            },  
            TestCase {
                expected: 1,
                input: concat!(
                    "#.###\n",
                    ".##.#\n",
                    "##.##\n",
                    ".#.#.\n",
                    ".##.#",
                ),
            },  
            TestCase {
                expected: 2,
                input: concat!(
                    "#..#\n",
                    ".##.\n",
                    ".##.\n",
                    "#..#",
                ),
            },  
            TestCase {
                expected: 2,
                input: concat!(
                    "#...#\n",
                    ".....\n",
                    "..#.#\n",
                    ".....\n",
                    "#.#.#",
                ),
            },  
            TestCase {
                expected: 2,
                input: concat!(
                    "#...#..\n",
                    ".......\n",
                    "..#...#\n",
                    ".......\n",
                    "#...#..\n",
                    ".......\n",
                    "..#...#",
                ),
            },  
            TestCase {
                expected: 2,
                input: concat!(
                    ".##..\n",
                    ".##.#\n",
                    ".....\n",
                    "#.##.\n",
                    "..##.",
                ),
            },  
            TestCase {
                expected: 5,
                input: concat!(
                    "#.#.#\n",
                    ".....\n",
                    "#.#.#\n",
                    ".....\n",
                    "#.#.#",

                ),
            },  
            TestCase {
                expected: 30,
                input: concat!(
                    "#####\n",
                    "#####\n",
                    "#####\n",
                    "#####\n",
                    "#####",
                ),
            },  
        ];    

        for tt in test_cases {
            let forest = parse_forest(tt.input);
            let actual = count_squares(&forest);
            assert_eq!(actual, tt.expected, "Failed for {} ({} != {})", 
                tt.input, actual, tt.expected);
        }
    }

    #[test]
    fn day3_part2() {
        let test_cases = [
            TestCase {
                expected: 1,
                input: concat!(
                    "#...#\n",
                    ".....\n",
                    ".....\n",
                    ".....\n",
                    "#...#",
                ),
            },
            TestCase {
                expected: 1,
                input: concat!(
                    ".#...\n",
                    "....#\n",
                    ".....\n",
                    "#....\n",
                    "...#.",
                ),
            },
            TestCase {
                expected: 1,
                input: concat!(
                    "..#..\n",
                    ".....\n",
                    "#...#\n",
                    ".....\n",
                    "..#..\n",
                ),
            },
            TestCase {
                expected: 1,
                input: concat!(
                    "....#..\n",
                    ".......\n",
                    "#......\n",
                    ".......\n",
                    "......#\n",
                    ".......\n",
                    "..#....",
                ),
            },
            TestCase {
                expected: 6,
                input: concat!(
                    "#..#..#\n",
                    ".......\n",
                    ".......\n",
                    "#..#..#\n",
                    ".......\n",
                    ".......\n",
                    "#..#..#",
                ),
            },
            TestCase {
                expected: 6,
                input: concat!(
                    "..#....\n",
                    "....#..\n",
                    ".#....#\n",
                    "...#...\n",
                    "#....#.\n",
                    "..#....\n",
                    "....#..\n",
                ),
            },
            TestCase {
                expected: 5,
                input: concat!(
                    "#.###\n",
                    ".##.#\n",
                    "##.##\n",
                    ".#.#.\n",
                    ".##.#\n",
                ),
            },
            TestCase {
                expected: 196,
                input: concat!(
                    "#######\n",
                    "#######\n",
                    "#######\n",
                    "#######\n",
                    "#######\n",
                    "#######\n",
                    "#######\n",
                ),
            },
        ];

        for tt in test_cases {
            let forest = parse_forest(tt.input);
            let actual = count_rotated_squares(&forest);
            assert_eq!(actual, tt.expected, "Failed for {} ({} != {})", 
                tt.input, actual, tt.expected);
        }
    }
}

