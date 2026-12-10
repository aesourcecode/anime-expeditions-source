local Surveys = {}

Surveys.Example1 = {
    DisplayName = "Survey #1",
    Questions = {
        {
            Prompt = "Rate us based off your overall experience in Anime Expeditions",
            Type = "Rating",
            MaxRating = 10
        },
        {
            Prompt = "Which of these do you think we can improve on the most (can select multiple)",
            Type = "MultipleChoice",
            MaxChoices = 2,
            Choices = {
                {
                    Choice = "Unique Gamemodes"
                },
                {
                    Choice = "More long term content"
                }
            }
        },
        {
            Prompt = "In your opinion, how could AE improve?",
            Type = "Text"
        },
        {
            Prompt = "Is AE a good game?",
            Type = "TrueOrFalse"
        }
    }
}

Surveys.BeginnerPlayerSurvey = {
    DisplayName = "New Player Survey",
    Questions = {
        {
            Prompt = "Before today, how much experience did you have with tower defense games?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "None"
                },
                {
                    Choice = "A little"
                },
                {
                    Choice = "A fair amount"
                },
                {
                    Choice = "A lot"
                }
            }
        },
        {
            Prompt = "How clear was it what you should do when you first joined?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Very unclear"
                },
                {
                    Choice = "Somewhat unclear"
                },
                {
                    Choice = "Neither clear nor unclear"
                },
                {
                    Choice = "Somewhat clear"
                },
                {
                    Choice = "Very clear"
                }
            }
        },
        {
            Prompt = "How did the difficulty of your first few matches feel?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Much too easy"
                },
                {
                    Choice = "Slightly too easy"
                },
                {
                    Choice = "About right"
                },
                {
                    Choice = "Slightly too hard"
                },
                {
                    Choice = "Much too hard"
                }
            }
        },
        {
            Prompt = "What was the most enjoyable part of your first hour?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Winning matches"
                },
                {
                    Choice = "Planning my team"
                },
                {
                    Choice = "Improving my units"
                },
                {
                    Choice = "Collecting characters"
                },
                {
                    Choice = "Playing with others"
                },
                {
                    Choice = "Presentation and effects"
                },
                {
                    Choice = "Nothing yet"
                },
                {
                    Choice = "Other"
                }
            }
        },
        {
            Prompt = "If we could improve one thing before your next session, what should it be?",
            Type = "Text"
        }
    }
}

Surveys.VeteranPlayerSurvey = {
    DisplayName = "Veteran Player Survey",
    Questions = {
        {
            Prompt = "Which best describes your experience with TDS?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Played casually"
                },
                {
                    Choice = "Regularly cleared standard content"
                },
                {
                    Choice = "Regularly tackled difficult content"
                },
                {
                    Choice = "Optimized strategies or helped others learn"
                }
            }
        },
        {
            Prompt = "What usually keeps you coming back to a tower defense game?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Mastering difficult content"
                },
                {
                    Choice = "Collecting units"
                },
                {
                    Choice = "Trying strategies"
                },
                {
                    Choice = "Playing with friends"
                },
                {
                    Choice = "Events and updates"
                },
                {
                    Choice = "Progression"
                },
                {
                    Choice = "Other"
                }
            }
        },
        {
            Prompt = "What would most motivate you to replay content you have already beaten?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Better rewards"
                },
                {
                    Choice = "Harder modifiers"
                },
                {
                    Choice = "Different viable strategies"
                },
                {
                    Choice = "Challenges or achievements"
                },
                {
                    Choice = "Helping friends"
                },
                {
                    Choice = "Nothing"
                },
                {
                    Choice = "Other"
                }
            }
        },
        {
            Prompt = "What would most influence whether Anime Expeditions becomes one of your regular games?",
            Type = "MultipleChoice",
            MaxChoices = 1,
            Choices = {
                {
                    Choice = "Strategic depth"
                },
                {
                    Choice = "Challenging content"
                },
                {
                    Choice = "Progression pace"
                },
                {
                    Choice = "Collection goals"
                },
                {
                    Choice = "Playing with friends"
                },
                {
                    Choice = "Updates"
                },
                {
                    Choice = "Performance"
                },
                {
                    Choice = "Other"
                }
            }
        },
        {
            Prompt = "What is one specific change that would make the game more rewarding for an experienced TDS player?",
            Type = "Text"
        }
    }
}

return Surveys
